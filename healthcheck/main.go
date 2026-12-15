// Command healthcheck is the container health check of the distroless EverShop
// image (there is no shell or curl in it).
//
// It sends GET to -url and exits 0 when the answer has a status below 500
// (EverShop has no health route; any page rendered without a server error
// means the application is up). Redirects are not followed. Exit 1 otherwise.
package main

import (
	"flag"
	"fmt"
	"io"
	"net/http"
	"os"
	"time"
)

func main() {
	url := flag.String("url", "http://127.0.0.1:3000/", "URL to request")
	timeout := flag.Duration("timeout", 5*time.Second, "timeout of the whole request")
	flag.Parse()

	if err := check(*url, *timeout); err != nil {
		fmt.Fprintln(os.Stderr, "healthcheck:", err)
		os.Exit(1)
	}
}

func check(url string, timeout time.Duration) error {
	client := &http.Client{
		Timeout: timeout,
		// No proxy from the environment: the check targets the container itself.
		Transport: &http.Transport{Proxy: nil, DisableKeepAlives: true},
		CheckRedirect: func(*http.Request, []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
	req, err := http.NewRequest(http.MethodGet, url, nil)
	if err != nil {
		return err
	}
	req.Header.Set("User-Agent", "healthcheck")
	resp, err := client.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	_, _ = io.Copy(io.Discard, io.LimitReader(resp.Body, 1<<20))

	if resp.StatusCode >= 500 {
		return fmt.Errorf("%s answered %d", url, resp.StatusCode)
	}
	fmt.Printf("%s answered %d\n", url, resp.StatusCode)
	return nil
}

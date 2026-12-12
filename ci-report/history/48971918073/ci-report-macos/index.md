# ci-report/ci-report-macos — failure

Step logs:
- [npm-ci.log](./npm-ci.log) (143 bytes)
- [vitest.log](./vitest.log) (53736 bytes)

### vitest — FAILED (exit 1)

```
/* assert on the output */

This ensures that you're testing the behavior the user would see in the browser. Learn more at https://react.dev/link/wrap-tests-with-act
An update to DownloadTab inside a test was not wrapped in act(...).

When testing, code that causes React state updates should be wrapped into act(...):

act(() => {
  /* fire events that update state */
});
/* assert on the output */

This ensures that you're testing the behavior the user would see in the browser. Learn more at https://react.dev/link/wrap-tests-with-act

[90mstderr[2m | tests/queue-ui.test.tsx[2m > [22m[2mQueue UI[2m > [22m[2mU-6: icon buttons carry accessible labels and tooltips
[22m[39mAn update to DownloadTab inside a test was not wrapped in act(...).

When testing, code that causes React state updates should be wrapped into act(...):

act(() => {
  /* fire events that update state */
});
/* assert on the output */

This ensures that you're testing the behavior the user would see in the browser. Learn more at https://react.dev/link/wrap-tests-with-act
An update to DownloadTab inside a test was not wrapped in act(...).

When testing, code that causes React state updates should be wrapped into act(...):

act(() => {
  /* fire events that update state */
});
/* assert on the output */

This ensures that you're testing the behavior the user would see in the browser. Learn more at https://react.dev/link/wrap-tests-with-act
An update to DownloadTab inside a test was not wrapped in act(...).

When testing, code that causes React state updates should be wrapped into act(...):

act(() => {
  /* fire events that update state */
});
/* assert on the output */

This ensures that you're testing the behavior the user would see in the browser. Learn more at https://react.dev/link/wrap-tests-with-act

 [32m✓[39m tests/queue-ui.test.tsx [2m([22m[2m21 tests[22m[2m)[22m[33m 1024[2mms[22m[39m
 [32m✓[39m tests/settings.test.tsx [2m([22m[2m18 tests[22m[2m)[22m[33m 1935[2mms[22m[39m
   [32m✓[39m Settings sections (S-3) [2m(5)[22m
     [33m[2m✓[22m[39m renders all seven sections, each with its own reset button[33m 445[2mms[22m[39m
 [32m✓[39m tests/release-manifest.test.ts [2m([22m[2m16 tests[22m[2m)[22m[32m 111[2mms[22m[39m
 [32m✓[39m tests/download-tab.test.tsx [2m([22m[2m15 tests[22m[2m)[22m[33m 901[2mms[22m[39m
   [32m✓[39m Download tab (queue) [2m(15)[22m
     [33m[2m✓[22m[39m renders URL field, mp3/video toggle and the Add to queue button[33m 381[2mms[22m[39m
 [32m✓[39m tests/cookie-flow.test.tsx [2m([22m[2m5 tests[22m[2m)[22m[33m 730[2mms[22m[39m
   [32m✓[39m cookie fallback flow [2m(5)[22m
     [33m[2m✓[22m[39m cookie-issue failure shows the sentence, guidance hint and Add cookies.txt[33m 402[2mms[22m[39m
 [32m✓[39m tests/strings-lint.test.tsx [2m([22m[2m1 test[22m[2m)[22m[32m 136[2mms[22m[39m

[31m⎯⎯⎯⎯⎯⎯⎯[39m[1m[41m Failed Tests 1 [49m[22m[31m⎯⎯⎯⎯⎯⎯⎯[39m

[41m[1m FAIL [22m[49m tests/history-tab.test.tsx[2m > [22mMissing-file check (H-6)[2m > [22mmarks a row whose file is gone and offers Remove, not Open
[31m[1mTestingLibraryElementError[22m: Unable to find an element by: [data-testid="file-missing"]

Ignored nodes: comments, script, style
[36m<li[31m
  [33mclass[31m=[32m"history-row ok  "[31m
  [33mdata-testid[31m=[32m"entry-0"[31m
[36m>[31m
  [36m<input[31m
    [33maria-label[31m=[32m"Select A day in the mountains"[31m
    [33mclass[31m=[32m"row-check"[31m
    [33mdata-testid[31m=[32m"row-select"[31m
    [33mtype[31m=[32m"checkbox"[31m
  [36m/>[31m
  [36m<span[31m
    [33mclass[31m=[32m"status-dot"[31m
    [33mdata-testid[31m=[32m"status-ok"[31m
  [36m/>[31m
  [36m<div[31m
    [33maria-hidden[31m=[32m"true"[31m
    [33mclass[31m=[32m"row-thumb"[31m
  [36m>[31m
    [36m<img[31m
      [33malt[31m=[32m""[31m
      [33mclass[31m=[32m"history-thumb"[31m
      [33mdata-testid[31m=[32m"history-thumb"[31m
      [33msrc[31m=[32m"data:image/png;base64,AAA"[31m
    [36m/>[31m
  [36m</div>[31m
  [36m<span[31m
    [33maria-hidden[31m=[32m"true"[31m
    [33mdata-testid[31m=[32m"icon-video"[31m
  [36m>[31m
    [0m🎬[0m
  [36m</span>[31m
  [36m<div[31m
    [33mclass[31m=[32m"row-main"[31m
  [36m>[31m
    [36m<div[31m
      [33mclass[31m=[32m"row-line1"[31m
    [36m>[31m
      [36m<span[31m
        [33mclass[31m=[32m"title"[31m
        [33mtitle[31m=[32m"https://youtu.be/watch?v=1"[31m
      [36m>[31m
        [0mA day in the mountains[0m
      [36m</span>[31m
      [36m<span[31m
        [33mclass[31m=[32m"platform-badge"[31m
      [36m>[31m
        [0mYouTube[0m
      [36m</span>[31m
    [36m</div>[31m
    [36m<div[31m
      [33mclass[31m=[32m"row-meta"[31m
    [36m>[31m
      [36m<span[31m
        [33mdata-testid[31m=[32m"row-channel"[31m
      [36m>[31m
        [0mOutdoors Lab[0m
      [36m</span>[31m
      [36m<span[31m
        [33mdata-testid[31m=[32m"row-meta"[31m
      [36m>[31m
        [0mVideo · Universal MP4 · 1080p · mp4[0m
      [36m</span>[31m
      [36m<span>[31m
        [0m4:05[0m
      [36m</span>[31m
      [36m<span[31m
        [33mdata-testid[31m=[32m"row-size"[31m
      [36m>[31m
        [0m40 MB[0m
      [36m</span>[31m
    [36m</div>[31m
  [36m</div>[31m
  [36m<span[31m
    [33mclass[31m=[32m"when"[31m
  [36m>[31m
    [0mOct 18, 2025, 3:07 PM[0m
  [36m</span>[31m
  [36m<div[31m
    [33mclass[31m=[32m"row-actions"[31m
  [36m>[31m
    [36m<button[31m
      [33mclass[31m=[32m"icon-btn"[31m
      [33mdata-testid[31m=[32m"row-open"[31m
    [36m>[31m
      [0mOpen[0m
    [36m</button>[31m
    [36m<div[31m
      [33mclass[31m=[32m"job-menu"[31m
    [36m>[31m
      [36m<span[31m
        [33mclass[31m=[32m"tip-wrap"[31m
      [36m>[31m
        [36m<button[31m
          [33maria-expanded[31m=[32m"false"[31m
          [33maria-label[31m=[32m"More actions"[31m
          [33mclass[31m=[32m"icon-btn"[31m
        [36m>[31m
          [0m⋯[0m
        [36m</button>[31m
        [36m<span[31m
          [33mclass[31m=[32m"tip"[31m
          [33mrole[31m=[32m"tooltip"[31m
        [36m>[31m
          [0mMore actions[0m
        [36m</span>[31m
      [36m</span>[31m
    [36m</div>[31m
  [36m</div>[31m
[36m</li>[31m[39m
[90m [2m❯[22m Object.getElementError node_modules/@testing-library/dom/dist/config.js:[2m37:19[22m[39m
[90m [2m❯[22m node_modules/@testing-library/dom/dist/query-helpers.js:[2m76:38[22m[39m
[90m [2m❯[22m node_modules/@testing-library/dom/dist/query-helpers.js:[2m52:17[22m[39m
[90m [2m❯[22m node_modules/@testing-library/dom/dist/query-helpers.js:[2m95:19[22m[39m
[36m [2m❯[22m tests/history-tab.test.tsx:[2m335:24[22m[39m
    [90m333|[39m     await screen.findByText("A day in the mountains");
    [90m334|[39m     const row = screen.getByText("A day in the mountains").closest("li…
    [90m335|[39m     expect(within(row).getByTestId("file-missing")).toBeInTheDocument(…
    [90m   |[39m                        [31m^[39m
    [90m336|[39m     expect(within(row).queryByTestId("row-open")).not.toBeInTheDocumen…
    [90m337|[39m     expect(within(row).getByTestId("row-redownload")).toBeInTheDocumen…

[31m[2m⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯[1/1]⎯[22m[39m


[2m Test Files [22m [1m[31m1 failed[39m[22m[2m | [22m[1m[32m8 passed[39m[22m[90m (9)[39m
[2m      Tests [22m [1m[31m1 failed[39m[22m[2m | [22m[1m[32m144 passed[39m[22m[90m (145)[39m
[2m   Start at [22m 12:04:08
[2m   Duration [22m 11.87s[2m (tests 49%, environment 37%, import 9%, transform 4%)[22m

[2mEnvironment [22m [33mjsdom was created 9 times[39m[2m · 7.93s total, 37% of tracked time[22m
[2m            [22m [2mcreate it once per worker with [22m[33mpool: 'vmThreads'[39m[2m (keeps per-file isolation) or [22m[33misolate: false[39m[2m (shares it across files)[22m
[2m            [22m [2mlearn more: https://vitest.dev/guide/improving-performance#test-environments[22m


::error file=/Users/runner/work/winch/winch/tests/history-tab.test.tsx,title=tests/history-tab.test.tsx > Missing-file check (H-6) > marks a row whose file is gone and offers Remove%2C not Open,line=335,column=24::TestingLibraryElementError: Unable to find an element by: [data-testid="file-missing"]%0A%0AIgnored nodes: comments, script, style%0A<li%0A  class="history-row ok  "%0A  data-testid="entry-0"%0A>%0A  <input%0A    aria-label="Select A day in the mountains"%0A    class="row-check"%0A    data-testid="row-select"%0A    type="checkbox"%0A  />%0A  <span%0A    class="status-dot"%0A    data-testid="status-ok"%0A  />%0A  <div%0A    aria-hidden="true"%0A    class="row-thumb"%0A  >%0A    <img%0A      alt=""%0A      class="history-thumb"%0A      data-testid="history-thumb"%0A      src="data:image/png;base64,AAA"%0A    />%0A  </div>%0A  <span%0A    aria-hidden="true"%0A    data-testid="icon-video"%0A  >%0A    🎬%0A  </span>%0A  <div%0A    class="row-main"%0A  >%0A    <div%0A      class="row-line1"%0A    >%0A      <span%0A        class="title"%0A        title="https://youtu.be/watch?v=1"%0A      >%0A        A day in the mountains%0A      </span>%0A      <span%0A        class="platform-badge"%0A      >%0A        YouTube%0A      </span>%0A    </div>%0A    <div%0A      class="row-meta"%0A    >%0A      <span%0A        data-testid="row-channel"%0A      >%0A        Outdoors Lab%0A      </span>%0A      <span%0A        data-testid="row-meta"%0A      >%0A        Video · Universal MP4 · 1080p · mp4%0A      </span>%0A      <span>%0A        4:05%0A      </span>%0A      <span%0A        data-testid="row-size"%0A      >%0A        40 MB%0A      </span>%0A    </div>%0A  </div>%0A  <span%0A    class="when"%0A  >%0A    Oct 18, 2025, 3:07 PM%0A  </span>%0A  <div%0A    class="row-actions"%0A  >%0A    <button%0A      class="icon-btn"%0A      data-testid="row-open"%0A    >%0A      Open%0A    </button>%0A    <div%0A      class="job-menu"%0A    >%0A      <span%0A        class="tip-wrap"%0A      >%0A        <button%0A          aria-expanded="false"%0A          aria-label="More actions"%0A          class="icon-btn"%0A        >%0A          ⋯%0A        </button>%0A        <span%0A          class="tip"%0A          role="tooltip"%0A        >%0A          More actions%0A        </span>%0A      </span>%0A    </div>%0A  </div>%0A</li>%0A ❯ Object.getElementError node_modules/@testing-library/dom/dist/config.js:37:19%0A ❯ node_modules/@testing-library/dom/dist/query-helpers.js:76:38%0A ❯ node_modules/@testing-library/dom/dist/query-helpers.js:52:17%0A ❯ node_modules/@testing-library/dom/dist/query-helpers.js:95:19%0A ❯ tests/history-tab.test.tsx:335:24%0A%0A
```

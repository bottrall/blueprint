// Safari drops the first event after a resize: https://bugs.webkit.org/show_bug.cgi?id=1
export const oneLine = 1;

// The API rejects an empty list, so the call is skipped instead:
// https://github.com/example/api/issues/1
// It goes once that's fixed.
export const wrapped = 2;

/*
 * The parser reads a trailing comma as an extra argument.
 * https://github.com/example/parser/issues/2
 */
export const block = 3;

export const trailing = 4; // http://example.com/issues/3

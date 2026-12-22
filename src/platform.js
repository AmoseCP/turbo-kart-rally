const options = new URLSearchParams(globalThis.location?.search);
export const handheld = options.get('handheld') === '1';
export const desktopApp = options.get('desktopApp') === '1';

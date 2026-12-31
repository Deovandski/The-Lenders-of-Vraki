// Shared helpers for pages and components.
import config from '../../site.config.json' with { type: 'json' };

export const site = config;

// One source for what the site says about itself. Pages, the layout and the app manifest read these; don't type them
// again anywhere (see "One source" in CLAUDE.md).
/** The site's name: header, home page, browser tab and installed app. */
export const SITE_NAME = 'The Lenders of Vraki';
/** One or two sentences: the home page's description for search engines and link previews, and the app's. */
export const SITE_DESCRIPTION = 'An idle game about lending money across seven centuries of the #HusbandOutWorld world. Lend fairly and grow slowly, or pile on the debt and draw ire, while factions rise and fall around you and Forway wants its share. No ads, no timers to pay past, no purchases, and open source.';
/** What a shared link shows (LinkedIn, WhatsApp, Discord…): a 1200 × 630 picture in public/, made by
 *  tools/hero_art.py with the hero's town and title, and its description. */
export const LINK_PREVIEW = { src: 'link-preview.jpg', alt: 'The Lenders of Vraki: a town at night around one bright lending office, lit homes on its left and boarded-up ones on its right' };
/** Browser bar and app colour: the icon's background. CSS can't import this, so --night in site.css repeats it. */
export const THEME_COLOR = '#16121c';
/** localStorage key for Settings. Base.astro puts it on <html data-store>, where its inline script and
 *  src/scripts/settings.ts both read it. */
export const STORAGE_KEY = 'The-Lenders-of-Vraki-site';

/** The base path without a trailing slash: "" at a domain root, or "/<repo>" on github.io. */
export const BASE = (config.base || '').replace(/\/$/, '');

/** A link inside the site: url('debug/') -> "/debug/", after the base path if there is one. tools/i18n.ts moves these into each language. */
export function url(path = ''): string {
  return `${BASE}/${path.replace(/^\//, '')}`;
}

/** The repository on GitHub, for "source" and "issues" links. */
export const REPO_URL = 'https://github.com/Deovandski/The-Lenders-of-Vraki';

/** The header menu (NavMenu in Base.astro): a row of links on wide screens, a drop-down on phones. Add a page by adding
 *  a file under src/pages/ and, if it belongs in the menu, a line here. An empty list shows no menu at all. */
export const NAV: { href: string; label: string }[] = [
  { href: url('play/'), label: 'Play' },
  { href: url('#about'), label: 'What it is' },
  { href: url('#terms'), label: 'Fair or shark' },
  { href: url('#docs'), label: 'Docs' },
  { href: url('#privacy'), label: 'Privacy' },
  { href: REPO_URL, label: 'GitHub' },
];

/** Is this menu link the page you're on? A link to a page matches that page and the pages under it; the home link only matches the home page. Links to a #section or another site never do. */
export function isCurrent(href: string, pathname: string): boolean {
  if (href.includes('#') || /^[a-z]+:/i.test(href)) return false;
  const path = (p: string) => p.replace(/\/?$/, '/');
  return path(href) === url() ? path(pathname) === url() : path(pathname).startsWith(path(href));
}

/** Where else to go: the series, its lore and the author. */
export const LINKS = {
  series: 'https://www.husbandoutworld.com/',
  lore: 'https://github.com/Deovandski/HusbandOutWorld',
  campaign: 'https://github.com/Deovandski/Vraki-West-March-Campaign-D-D',
  sinoi: 'https://deovandski.github.io/Sinoi-the-fisherman/',
  amazon: 'https://www.amazon.com/dp/B0BT5XM4QC',
  whitePaper: `${REPO_URL}/blob/main/docs/white-paper/README.md`,
  ai: `${REPO_URL}/blob/main/AI-DISCLOSURE.md`,
};

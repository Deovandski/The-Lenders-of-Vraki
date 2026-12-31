// Where the rules for translating and the spelling of every name are: vraki-atlas's translations/, the one home of both for
// every project of #HusbandOutWorld. Its README.md there says how to read them. Nothing of it is kept here: tools/i18n.ts and
// tools/game-i18n.ts tell whoever translates where to look, and tools/world.ts takes the names the game shows.

/** This project in rules.json, which says which extra lists of words it reads. */
export const PROJECT = 'lenders';
const HOME = 'https://raw.githubusercontent.com/Deovandski/vraki-atlas/main/translations';

/** What a work file says about a language, so nobody has to look for it. */
export const whereToLook = (lang: string): { rules: string; glossary: string } => ({ rules: `${HOME}/rules.json`, glossary: `${HOME}/glossary/${lang}.json` });

type Words = Record<string, string>;
export interface Rules { format: number; languages: { code: string; names: 'sound' | 'latin' }[]; projects: { id: string; words: string[] }[] }
export interface Glossary { format: number; names: Words; landmarks: Words; terms: Words; projects: Record<string, Words> }

/** How a language spells a name, or undefined when the glossary doesn't have it. A town's name is coined, so it never takes
 *  the translated name of a landmark or of a water region that is called the same (Ganyrami Bay is a village and a bay). */
export function speller(rules: Rules, lang: string, glossary: Glossary): (name: string, town: boolean) => string | undefined {
  if (rules.format !== 1 || glossary.format !== 1) throw new Error(`vraki-atlas's translations/ are format ${rules.format}, and ${lang}'s glossary is format ${glossary.format}: tools/translation-rules.ts reads format 1`);
  const project = rules.projects.find((p) => p.id === PROJECT), language = rules.languages.find((l) => l.code === lang);
  if (!project || !language) throw new Error(`vraki-atlas's translations/rules.json has no ${project ? `language "${lang}"` : `project "${PROJECT}"`}`);
  // In the order its README gives: the first list that has a name wins.
  const more = project.words.map((w) => glossary.projects[w] ?? {}), coined = [glossary.names, glossary.terms, ...more];
  const find = (lists: Words[], name: string): string | undefined => lists.find((words) => Object.hasOwn(words, name))?.[name];
  return (name, town) => {
    if (!town || !Object.hasOwn(glossary.landmarks, name)) return find([glossary.names, glossary.landmarks, glossary.terms, ...more], name);
    return find(coined, name) ?? (language.names === 'latin' ? name : undefined);
  };
}

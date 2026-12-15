import { defineConfig, type DefaultTheme } from 'vitepress'

// The address of the repository: it adds a GitHub link at the top and
// "Edit this page" at the bottom of each page.
const repository = 'https://github.com/xel-framework/xel'

// The name of a heading's link, the same as GitHub makes it: links with a # work in both.
const slugify = (text: string) =>
  text.trim().toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, '').replace(/\s/g, '-')

const english: DefaultTheme.SidebarItem[] = [
  {
    text: 'Getting started',
    items: [
      { text: 'Introduction', link: '/' },
      { text: 'Installation', link: '/getting-started/installation' },
      { text: 'Backups and updates', link: '/getting-started/updating' },
      { text: 'Writing a script', link: '/getting-started/scripting' },
    ],
  },
  {
    text: 'xel_core',
    items: [
      { text: 'Overview', link: '/xel_core/overview' },
      {
        text: 'Configuration',
        collapsed: true,
        items: [
          { text: 'Main settings', link: '/xel_core/configuration/main' },
          { text: 'Staff groups', link: '/xel_core/configuration/groups' },
          { text: 'Jobs', link: '/xel_core/configuration/jobs' },
          { text: 'Gangs', link: '/xel_core/configuration/gangs' },
          { text: 'Items', link: '/xel_core/configuration/items' },
          { text: 'Weapons', link: '/xel_core/configuration/weapons' },
          { text: 'Looks', link: '/xel_core/configuration/looks' },
          { text: 'Languages', link: '/xel_core/configuration/languages' },
        ],
      },
      {
        text: 'Shared',
        collapsed: true,
        items: [
          { text: 'Functions', link: '/xel_core/shared/functions' },
          { text: 'Data', link: '/xel_core/shared/data' },
        ],
      },
      {
        text: 'Server',
        collapsed: true,
        items: [
          { text: 'Functions', link: '/xel_core/server/functions' },
          { text: 'Player object', link: '/xel_core/server/player' },
          { text: 'Events', link: '/xel_core/server/events' },
          { text: 'Commands', link: '/xel_core/commands' },
          { text: 'Reasons', link: '/xel_core/reasons' },
        ],
      },
      {
        text: 'Client',
        collapsed: true,
        items: [
          { text: 'Functions', link: '/xel_core/client/functions' },
          { text: 'Events', link: '/xel_core/client/events' },
        ],
      },
      { text: 'Interface', link: '/xel_core/interface' },
      { text: 'Places', link: '/xel_core/places' },
      { text: 'Inventory', link: '/xel_core/inventory' },
      { text: 'Vehicles', link: '/xel_core/vehicles' },
      { text: 'Database', link: '/xel_core/database' },
    ],
  },
  {
    text: 'Add-on resources',
    items: [
      { text: 'xel_banking', link: '/addons/xel_banking' },
      { text: 'xel_garage', link: '/addons/xel_garage' },
      { text: 'xel_shops', link: '/addons/xel_shops' },
      { text: 'xel_society', link: '/addons/xel_society' },
      { text: 'xel_jobs', link: '/addons/xel_jobs' },
      { text: 'xel_template', link: '/addons/xel_template' },
    ],
  },
  {
    text: 'More',
    items: [
      { text: 'Coming from ESX or QBCore', link: '/from-fivem' },
      { text: 'Platform limits', link: '/limits' },
    ],
  },
  {
    text: 'Contributing',
    collapsed: true,
    items: [
      { text: 'Architecture', link: '/dev/architecture' },
      { text: 'Testing', link: '/dev/testing' },
      { text: 'Internal contracts', link: '/dev/contracts' },
    ],
  },
]

const french: DefaultTheme.SidebarItem[] = [
  {
    text: 'Pour commencer',
    items: [
      { text: 'Présentation', link: '/fr/' },
      { text: 'Installation', link: '/fr/installation' },
      { text: 'Configuration', link: '/fr/configuration' },
      { text: 'Commandes', link: '/fr/commands' },
      { text: 'Lieux', link: '/fr/places' },
    ],
  },
  {
    text: 'En anglais',
    items: [
      { text: 'Sauvegardes et mises à jour', link: '/getting-started/updating' },
      { text: 'Écrire un script', link: '/getting-started/scripting' },
      { text: 'Fonctions du serveur', link: '/xel_core/server/functions' },
      { text: "L'objet joueur", link: '/xel_core/server/player' },
      { text: 'Interface', link: '/xel_core/interface' },
      { text: 'Venir d\'ESX ou de QBCore', link: '/from-fivem' },
      { text: 'Limites de la plateforme', link: '/limits' },
    ],
  },
]

export default defineConfig({
  title: 'XEL',
  description: 'A roleplay framework for sixm servers',
  base: process.env.DOCS_BASE || '/', // "/name-of-the-repository/" on GitHub Pages
  markdown: { anchor: { slugify } },
  themeConfig: {
    search: {
      provider: 'local',
      options: {
        locales: {
          fr: {
            translations: {
              button: { buttonText: 'Rechercher', buttonAriaLabel: 'Rechercher' },
              modal: {
                displayDetails: 'Afficher les détails',
                resetButtonTitle: 'Effacer',
                backButtonTitle: 'Fermer',
                noResultsText: 'Aucun résultat pour',
                footer: { selectText: 'ouvrir', navigateText: 'naviguer', closeText: 'fermer' },
              },
            },
          },
        },
      },
    },
    socialLinks: repository ? [{ icon: 'github', link: repository }] : [],
    editLink: repository ? { pattern: `${repository}/edit/main/docs/:path`, text: 'Edit this page' } : undefined,
    i18nRouting: false, // only a few pages exist in French: changing language leads to its first page
  },
  locales: {
    root: {
      label: 'English',
      lang: 'en',
      themeConfig: {
        nav: [
          { text: 'Installation', link: '/getting-started/installation' },
          { text: 'Functions', link: '/xel_core/server/functions' },
          { text: 'Commands', link: '/xel_core/commands' },
        ],
        sidebar: english,
        outline: { level: [2, 3], label: 'On this page' },
      },
    },
    fr: {
      label: 'Français',
      lang: 'fr',
      link: '/fr/',
      description: 'Un framework roleplay pour les serveurs sixm',
      themeConfig: {
        nav: [
          { text: 'Installation', link: '/fr/installation' },
          { text: 'Configuration', link: '/fr/configuration' },
          { text: 'Commandes', link: '/fr/commands' },
        ],
        sidebar: french,
        outline: { level: [2, 3], label: 'Sur cette page' },
        docFooter: { prev: 'Page précédente', next: 'Page suivante' },
        darkModeSwitchLabel: 'Apparence',
        lightModeSwitchTitle: 'Passer en clair',
        darkModeSwitchTitle: 'Passer en sombre',
        sidebarMenuLabel: 'Menu',
        returnToTopLabel: 'Haut de page',
        langMenuLabel: 'Changer de langue',
      },
    },
  },
})

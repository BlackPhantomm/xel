import DefaultTheme from 'vitepress/theme'
import Blips from './Blips.vue'
import './style.css'

export default {
  extends: DefaultTheme,
  enhanceApp({ app }) {
    app.component('Blips', Blips)
  },
}

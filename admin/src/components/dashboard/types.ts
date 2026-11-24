import type { RouteLocationRaw } from 'vue-router'

export interface BarItem {
  key: string
  label: string
  value: number
  /** Нейтральная серая полоска (выбывшие: отказ, спам). */
  muted?: boolean
  to?: RouteLocationRaw
}

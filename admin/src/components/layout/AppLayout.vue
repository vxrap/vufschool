<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { isAdmin } from '@/composables/auth'
import { newLeadsCount, startNewLeadsPolling, stopNewLeadsPolling } from '@/composables/newLeads'
import { siteUrl } from '@/format'
import AppIcon from '../ui/AppIcon.vue'
import type { IconName } from '../ui/icons'
import UserMenu from './UserMenu.vue'

interface NavItem {
  to: string
  label: string
  icon: IconName
  exact?: boolean
  /** Подсвечивать для всех адресов с этим началом. */
  prefix?: string
  adminOnly?: boolean
  badge?: boolean
}

const NAV: { title: string; items: NavItem[] }[] = [
  {
    title: 'Работа',
    items: [
      { to: '/', label: 'Сводка', icon: 'grid', exact: true },
      { to: '/leads', label: 'Заявки', icon: 'inbox', badge: true },
    ],
  },
  {
    title: 'Сайт',
    items: [
      { to: '/teachers', label: 'Преподаватели', icon: 'teacher' },
      { to: '/subjects', label: 'Предметы', icon: 'book' },
      { to: '/reviews', label: 'Отзывы', icon: 'star-outline' },
      { to: '/faq', label: 'Вопросы', icon: 'help' },
      { to: '/content', label: 'Главная страница', icon: 'layout' },
    ],
  },
  {
    title: 'Настройки',
    items: [
      { to: '/settings/prices', label: 'Цены', icon: 'ruble' },
      { to: '/settings/contacts', label: 'Контакты', icon: 'card' },
      { to: '/settings/seo', label: 'SEO', icon: 'globe' },
      { to: '/settings/notifications', label: 'Уведомления', icon: 'bell', adminOnly: true },
      { to: '/pages/privacy', label: 'Документы', icon: 'doc', prefix: '/pages' },
    ],
  },
  {
    title: 'Доступ',
    items: [{ to: '/users', label: 'Пользователи', icon: 'users', adminOnly: true }],
  },
]

const route = useRoute()
const router = useRouter()

const groups = computed(() =>
  NAV.map((group) => ({ ...group, items: group.items.filter((item) => !item.adminOnly || isAdmin.value) })).filter(
    (group) => group.items.length,
  ),
)

function isActive(item: NavItem): boolean {
  const path = route.path
  if (item.exact) return path === item.to
  const prefix = item.prefix ?? item.to
  return path === prefix || path.startsWith(`${prefix}/`)
}

/* ---------- Выдвижное меню на телефоне ---------- */

const drawerOpen = ref(false)
const mobile = ref(false)
const burger = ref<HTMLButtonElement>()
const sidebar = ref<HTMLElement>()
const main = ref<HTMLElement>()
let media: MediaQueryList | undefined

function syncMedia() {
  mobile.value = Boolean(media?.matches)
  if (!mobile.value) drawerOpen.value = false
}

function openDrawer() {
  drawerOpen.value = true
  void nextTick(() => sidebar.value?.querySelector<HTMLElement>('a, button')?.focus())
}

function closeDrawer(returnFocus = false) {
  if (!drawerOpen.value) return
  drawerOpen.value = false
  if (returnFocus) void nextTick(() => burger.value?.focus())
}

function onKeydown(event: KeyboardEvent) {
  if (event.key === 'Escape' && drawerOpen.value) closeDrawer(true)
}

// После перехода на другую страницу — фокус на основное содержимое (для клавиатуры и скринридеров).
const stopAfterEach = router.afterEach((to, from) => {
  if (to.path === from.path || !from.matched.length) return
  closeDrawer()
  void nextTick(() => main.value?.focus({ preventScroll: true }))
})

watch(
  () => route.fullPath,
  () => closeDrawer(),
)

onMounted(() => {
  media = window.matchMedia('(max-width: 1023px)')
  syncMedia()
  media.addEventListener('change', syncMedia)
  document.addEventListener('keydown', onKeydown)
  startNewLeadsPolling()
})

onBeforeUnmount(() => {
  media?.removeEventListener('change', syncMedia)
  document.removeEventListener('keydown', onKeydown)
  stopAfterEach()
  stopNewLeadsPolling()
})

const badgeText = computed(() => {
  const n = newLeadsCount.value ?? 0
  return n > 99 ? '99+' : String(n)
})
</script>

<template>
  <div class="shell">
    <a class="skip" href="#main">Перейти к содержимому</a>

    <header class="topbar" :inert="drawerOpen || undefined">
      <button
        ref="burger"
        type="button"
        class="topbar__burger"
        aria-controls="app-nav"
        :aria-expanded="drawerOpen"
        aria-label="Открыть меню"
        @click="openDrawer"
      >
        <AppIcon name="menu" />
      </button>
      <RouterLink to="/" class="brand">
        <span class="brand__mark" aria-hidden="true">V</span>
        <span class="brand__txt">VUF School<span>· админка</span></span>
      </RouterLink>
      <RouterLink
        v-if="newLeadsCount"
        :to="{ name: 'leads', query: { status: 'new' } }"
        class="topbar__new"
        :aria-label="`Новые заявки: ${newLeadsCount}`"
      >
        <AppIcon name="inbox" :size="18" />{{ badgeText }}
      </RouterLink>
    </header>

    <div v-if="drawerOpen" class="scrim" aria-hidden="true" @click="closeDrawer(true)" />

    <aside
      id="app-nav"
      ref="sidebar"
      class="side"
      :class="{ 'is-open': drawerOpen }"
      :aria-label="'Меню админки'"
      :aria-modal="mobile && drawerOpen ? 'true' : undefined"
      :role="mobile && drawerOpen ? 'dialog' : undefined"
    >
      <div class="side__brand">
        <RouterLink to="/" class="brand">
          <span class="brand__mark" aria-hidden="true">V</span>
          <span class="brand__txt">VUF School<span>· админка</span></span>
        </RouterLink>
        <button type="button" class="side__close" aria-label="Закрыть меню" @click="closeDrawer(true)">
          <AppIcon name="close" />
        </button>
      </div>

      <nav class="side__nav" aria-label="Разделы">
        <div v-for="group in groups" :key="group.title" class="side__group">
          <p class="side__group-title">{{ group.title }}</p>
          <ul>
            <li v-for="item in group.items" :key="item.to">
              <RouterLink
                :to="item.to"
                class="side__link"
                :class="{ 'is-active': isActive(item) }"
                :aria-current="isActive(item) ? 'page' : undefined"
              >
                <AppIcon :name="item.icon" />
                <span class="side__label">{{ item.label }}</span>
                <span v-if="item.badge && newLeadsCount" class="side__badge">
                  {{ badgeText }}<span class="sr-only"> новых</span>
                </span>
              </RouterLink>
            </li>
          </ul>
        </div>
      </nav>

      <div class="side__foot">
        <a :href="siteUrl('/')" target="_blank" rel="noopener" class="side__site">
          <AppIcon name="external" :size="18" />Открыть сайт
        </a>
        <UserMenu />
      </div>
    </aside>

    <div class="main-wrap" :inert="drawerOpen || undefined">
      <main id="main" ref="main" class="main" tabindex="-1">
        <!-- Ключ — запись маршрута: «новый преподаватель» → «преподаватель №5» монтирует страницу заново,
             а смена id внутри одной записи (заявка №5 → №6) переиспользует её. -->
        <RouterView v-slot="{ Component, route: current }">
          <component :is="Component" v-if="Component" :key="current.matched[current.matched.length - 1]?.path" />
        </RouterView>
      </main>
    </div>
  </div>
</template>

<style scoped>
.skip {
  position: absolute;
  left: 12px;
  top: -60px;
  z-index: 100;
  padding: 10px 14px;
  border-radius: 10px;
  background: var(--ink);
  color: #fff;
  font-weight: 600;
  text-decoration: none;
}

.skip:focus {
  top: 12px;
}

.brand {
  display: flex;
  align-items: center;
  gap: 10px;
  min-width: 0;
  text-decoration: none;
}

.brand__mark {
  position: relative;
  display: grid;
  place-items: center;
  flex: none;
  width: 36px;
  height: 36px;
  border-radius: 11px;
  background: var(--teal);
  color: #fff;
  font: 800 18px/1 var(--f-display);
}

.brand__mark::after {
  content: '';
  position: absolute;
  right: -3px;
  top: -3px;
  width: 11px;
  height: 11px;
  border-radius: 50%;
  background: var(--sun);
  border: 2px solid #fff;
}

.brand__txt {
  font: 800 17px/1.15 var(--f-display);
  color: var(--ink);
  letter-spacing: -0.01em;
  white-space: nowrap;
}

.brand__txt span {
  margin-left: 5px;
  font-weight: 500;
  color: var(--muted);
}

/* ---------- Боковое меню ---------- */

.side {
  position: fixed;
  inset: 0 auto 0 0;
  z-index: 40;
  display: flex;
  flex-direction: column;
  width: var(--sidebar-w);
  background: #fff;
  border-right: 1px solid var(--line);
}

.side__brand {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  padding: 18px 18px 10px;
}

.side__close {
  display: none;
  place-items: center;
  width: 40px;
  height: 40px;
  border: 0;
  border-radius: 10px;
  background: transparent;
  color: var(--muted);
}

.side__close:hover {
  background: var(--soft);
}

.side__nav {
  flex: 1;
  overflow-y: auto;
  padding: 0 12px 12px;
}

.side__group-title {
  margin: 16px 0 6px;
  padding: 0 12px;
  font-size: 11.5px;
  font-weight: 600;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: var(--faint);
}

.side__group ul {
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.side__link {
  display: flex;
  align-items: center;
  gap: 12px;
  min-height: 40px;
  padding: 8px 12px;
  border-radius: 10px;
  color: var(--text);
  font-size: 15px;
  font-weight: 500;
  text-decoration: none;
}

.side__link .icon {
  color: var(--muted);
}

.side__link:hover {
  background: var(--soft);
  color: var(--ink);
}

.side__link.is-active {
  background: var(--teal-50);
  color: var(--teal-2);
  font-weight: 600;
}

.side__link.is-active .icon {
  color: var(--teal);
}

.side__label {
  flex: 1;
  min-width: 0;
}

.side__badge {
  display: grid;
  place-items: center;
  min-width: 24px;
  height: 22px;
  padding: 0 7px;
  border-radius: 999px;
  background: var(--sun);
  color: var(--ink);
  font-size: 12px;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
}

.side__foot {
  display: flex;
  flex-direction: column;
  gap: 10px;
  padding: 12px;
  border-top: 1px solid var(--line);
}

.side__site {
  display: flex;
  align-items: center;
  gap: 10px;
  min-height: 40px;
  padding: 0 12px;
  border-radius: 10px;
  color: var(--teal);
  font-weight: 600;
  font-size: 14.5px;
  text-decoration: none;
}

.side__site:hover {
  background: var(--teal-50);
}

/* ---------- Основная часть ---------- */

.main-wrap {
  margin-left: var(--sidebar-w);
  min-height: 100dvh;
}

.main {
  display: block;
  min-height: 100dvh;
  outline: none;
}

.topbar,
.scrim {
  display: none;
}

@media (max-width: 1023px) {
  .topbar {
    position: sticky;
    top: 0;
    z-index: 30;
    display: flex;
    align-items: center;
    gap: 10px;
    height: var(--topbar-h);
    padding: 0 12px 0 8px;
    padding-top: env(safe-area-inset-top, 0px);
    background: rgba(255, 255, 255, 0.96);
    border-bottom: 1px solid var(--line);
    backdrop-filter: saturate(1.4) blur(10px);
  }

  .topbar__burger {
    display: grid;
    place-items: center;
    flex: none;
    width: 44px;
    height: 44px;
    border: 0;
    border-radius: 10px;
    background: transparent;
    color: var(--ink);
  }

  .topbar__burger:hover {
    background: var(--soft);
  }

  .topbar .brand__mark {
    width: 32px;
    height: 32px;
    font-size: 16px;
    border-radius: 10px;
  }

  .topbar .brand__txt {
    font-size: 16px;
  }

  .topbar__new {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    margin-left: auto;
    min-height: 36px;
    padding: 0 12px;
    border-radius: 999px;
    background: var(--sun);
    color: var(--ink);
    font-weight: 700;
    font-size: 14px;
    text-decoration: none;
  }

  .scrim {
    display: block;
    position: fixed;
    inset: 0;
    z-index: 35;
    background: rgba(15, 42, 54, 0.45);
  }

  .side {
    width: min(304px, 86vw);
    transform: translateX(-100%);
    visibility: hidden;
    transition:
      transform 0.22s ease,
      visibility 0s linear 0.22s;
  }

  .side.is-open {
    transform: none;
    visibility: visible;
    box-shadow: var(--sh);
    transition: transform 0.22s ease;
  }

  .side__close {
    display: grid;
  }

  .side__link {
    min-height: 44px;
  }

  .main-wrap {
    margin-left: 0;
  }

  .main {
    min-height: calc(100dvh - var(--topbar-h));
  }

  :global(html:has(.side.is-open)) {
    overflow: hidden;
  }
}

@media (max-width: 380px) {
  .topbar .brand__txt span {
    display: none;
  }
}
</style>

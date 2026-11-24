import { createRouter, createWebHistory } from 'vue-router'
import { onUnauthorized } from './api'
import { auth, clearUser, initSession } from './composables/auth'
import { toast } from './composables/toast'
import AppLayout from './components/layout/AppLayout.vue'
import { safeRedirect } from './navigation'
import LoginView from './views/LoginView.vue'

declare module 'vue-router' {
  interface RouteMeta {
    title?: string
    /** Страница доступна без входа. */
    public?: boolean
    /** Только для роли admin. */
    adminOnly?: boolean
  }
}

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    { path: '/login', name: 'login', component: LoginView, meta: { public: true, title: 'Вход' } },
    {
      path: '/',
      component: AppLayout,
      children: [
        { path: '', name: 'dashboard', component: () => import('./views/DashboardView.vue'), meta: { title: 'Сводка' } },
        { path: 'leads', name: 'leads', component: () => import('./views/LeadsView.vue'), meta: { title: 'Заявки' } },
        {
          path: 'leads/:id(\\d+)',
          name: 'lead',
          component: () => import('./views/LeadView.vue'),
          props: (route) => ({ id: Number(route.params.id) }),
          meta: { title: 'Заявка' },
        },
        { path: 'teachers', name: 'teachers', component: () => import('./views/TeachersView.vue'), meta: { title: 'Преподаватели' } },
        {
          path: 'teachers/new',
          name: 'teacher-new',
          component: () => import('./views/TeacherEditView.vue'),
          props: { id: null },
          meta: { title: 'Новый преподаватель' },
        },
        {
          path: 'teachers/:id(\\d+)',
          name: 'teacher',
          component: () => import('./views/TeacherEditView.vue'),
          props: (route) => ({ id: Number(route.params.id) }),
          meta: { title: 'Преподаватель' },
        },
        { path: 'subjects', name: 'subjects', component: () => import('./views/SubjectsView.vue'), meta: { title: 'Предметы' } },
        {
          path: 'subjects/new',
          name: 'subject-new',
          component: () => import('./views/SubjectEditView.vue'),
          props: { id: null },
          meta: { title: 'Новый предмет' },
        },
        {
          path: 'subjects/:id(\\d+)',
          name: 'subject',
          component: () => import('./views/SubjectEditView.vue'),
          props: (route) => ({ id: Number(route.params.id) }),
          meta: { title: 'Предмет' },
        },
        { path: 'reviews', name: 'reviews', component: () => import('./views/ReviewsView.vue'), meta: { title: 'Отзывы' } },
        { path: 'faq', name: 'faq', component: () => import('./views/FaqView.vue'), meta: { title: 'Вопросы и ответы' } },
        { path: 'content', name: 'content', component: () => import('./views/ContentView.vue'), meta: { title: 'Главная страница' } },
        { path: 'settings', redirect: '/settings/prices' },
        { path: 'settings/prices', name: 'prices', component: () => import('./views/PricesView.vue'), meta: { title: 'Цены' } },
        {
          path: 'settings/contacts',
          name: 'contacts',
          component: () => import('./views/ContactsView.vue'),
          meta: { title: 'Контакты и реквизиты' },
        },
        { path: 'settings/seo', name: 'seo', component: () => import('./views/SeoView.vue'), meta: { title: 'SEO' } },
        {
          path: 'settings/notifications',
          name: 'notifications',
          component: () => import('./views/NotificationsView.vue'),
          meta: { title: 'Уведомления', adminOnly: true },
        },
        { path: 'pages', redirect: '/pages/privacy' },
        {
          path: 'pages/:slug(privacy|offer)',
          name: 'page',
          component: () => import('./views/PageEditView.vue'),
          props: true,
          meta: { title: 'Документы' },
        },
        {
          path: 'users',
          name: 'users',
          component: () => import('./views/UsersView.vue'),
          meta: { title: 'Пользователи', adminOnly: true },
        },
        { path: 'profile', name: 'profile', component: () => import('./views/ProfileView.vue'), meta: { title: 'Профиль' } },
        {
          path: ':pathMatch(.*)*',
          name: 'not-found',
          component: () => import('./views/NotFoundView.vue'),
          meta: { title: 'Страница не найдена' },
        },
      ],
    },
  ],
  scrollBehavior(to, from, saved) {
    if (saved) return saved
    if (to.path === from.path) return false // смена фильтров в адресе — без прокрутки
    return { top: 0 }
  },
})

router.beforeEach(async (to) => {
  await initSession()
  if (auth.state === 'error') return true // App.vue покажет экран «нет связи» с повтором

  if (to.meta.public) {
    return to.name === 'login' && auth.user ? safeRedirect(to.query.redirect) : true
  }
  if (!auth.user) {
    return { name: 'login', query: to.fullPath === '/' ? {} : { redirect: to.fullPath } }
  }
  if (to.meta.adminOnly && auth.user.role !== 'admin') {
    toast.info('Этот раздел доступен только администратору.')
    return { name: 'dashboard' }
  }
  return true
})

router.afterEach((to) => {
  const title = to.meta.title
  document.title = title ? `${title} · VUF School` : 'VUF School · админка'
})

// Любой 401 от API: сессия закончилась — на вход, с возвратом на текущую страницу.
let redirecting = false
onUnauthorized(() => {
  const current = router.currentRoute.value
  const hadUser = Boolean(auth.user)
  clearUser()
  if (redirecting || current.name === 'login') return
  redirecting = true
  if (hadUser) toast.info('Сессия закончилась — войдите снова.')
  void router
    .push({ name: 'login', query: current.fullPath === '/' ? {} : { redirect: current.fullPath } })
    .finally(() => {
      redirecting = false
    })
})

export default router

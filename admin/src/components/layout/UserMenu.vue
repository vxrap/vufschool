<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, useId, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { errorMessage } from '@/api'
import { auth, logout } from '@/composables/auth'
import { toast } from '@/composables/toast'
import { initials } from '@/format'
import { ROLE_LABELS } from '@/labels'
import AppIcon from '../ui/AppIcon.vue'

const router = useRouter()
const route = useRoute()
const open = ref(false)
const busy = ref(false)
const root = ref<HTMLElement>()
const button = ref<HTMLButtonElement>()
const menuId = `um-${useId()}`

const user = computed(() => auth.user)
const avatar = computed(() => initials(user.value?.name || user.value?.email_address) || '?')

function close(returnFocus = false) {
  open.value = false
  if (returnFocus) button.value?.focus()
}

function onPointerDown(event: PointerEvent) {
  if (open.value && !root.value?.contains(event.target as Node)) close()
}

function onKeydown(event: KeyboardEvent) {
  if (open.value && event.key === 'Escape') close(true)
}

async function signOut() {
  busy.value = true
  try {
    await logout()
    toast.info('Вы вышли из админки')
  } catch (error) {
    toast.error(`Не удалось завершить сеанс на сервере: ${errorMessage(error)}`)
  } finally {
    busy.value = false
    close()
    await router.push({ name: 'login' })
  }
}

watch(() => route.fullPath, () => close())
onMounted(() => {
  document.addEventListener('pointerdown', onPointerDown)
  document.addEventListener('keydown', onKeydown)
})
onBeforeUnmount(() => {
  document.removeEventListener('pointerdown', onPointerDown)
  document.removeEventListener('keydown', onKeydown)
})
</script>

<template>
  <div v-if="user" ref="root" class="umenu">
    <div v-if="open" :id="menuId" class="umenu__pop">
      <RouterLink to="/profile" class="umenu__item"><AppIcon name="user" :size="18" />Профиль</RouterLink>
      <button type="button" class="umenu__item" :disabled="busy" @click="signOut">
        <AppIcon name="logout" :size="18" />Выйти
      </button>
    </div>
    <button
      ref="button"
      type="button"
      class="umenu__btn"
      :aria-expanded="open"
      :aria-controls="menuId"
      @click="open = !open"
    >
      <span class="umenu__avatar" aria-hidden="true">{{ avatar }}</span>
      <span class="umenu__who">
        <b>{{ user.name || user.email_address }}</b>
        <small>{{ ROLE_LABELS[user.role] }}</small>
      </span>
      <AppIcon :name="open ? 'chevron-down' : 'chevron-up'" :size="18" class="umenu__chev" />
    </button>
  </div>
</template>

<style scoped>
.umenu {
  position: relative;
}

.umenu__btn {
  display: flex;
  align-items: center;
  gap: 10px;
  width: 100%;
  padding: 8px 10px;
  border: 1px solid var(--line);
  border-radius: 12px;
  background: #fff;
  text-align: left;
}

.umenu__btn:hover {
  border-color: var(--teal);
}

.umenu__avatar {
  display: grid;
  place-items: center;
  flex: none;
  width: 36px;
  height: 36px;
  border-radius: 50%;
  background: var(--teal-50);
  color: var(--teal-2);
  font: 700 13px/1 var(--f-display);
}

.umenu__who {
  display: flex;
  flex-direction: column;
  min-width: 0;
  flex: 1;
}

.umenu__who b {
  font-size: 14px;
  font-weight: 600;
  color: var(--ink);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.umenu__who small {
  font-size: 12.5px;
  color: var(--muted);
}

.umenu__chev {
  color: var(--muted);
}

.umenu__pop {
  position: absolute;
  left: 0;
  right: 0;
  bottom: calc(100% + 6px);
  display: flex;
  flex-direction: column;
  padding: 6px;
  border: 1px solid var(--line);
  border-radius: 12px;
  background: #fff;
  box-shadow: var(--sh);
  z-index: 5;
}

.umenu__item {
  display: flex;
  align-items: center;
  gap: 10px;
  min-height: 42px;
  padding: 0 12px;
  border: 0;
  border-radius: 8px;
  background: transparent;
  color: var(--ink);
  font-size: 15px;
  font-weight: 500;
  text-decoration: none;
  text-align: left;
}

.umenu__item:hover {
  background: var(--soft);
  color: var(--teal-2);
}

.umenu__item .icon {
  color: var(--muted);
}
</style>

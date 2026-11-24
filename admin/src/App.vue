<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import AppButton from './components/ui/AppButton.vue'
import AppIcon from './components/ui/AppIcon.vue'
import AppSpinner from './components/ui/AppSpinner.vue'
import ConfirmHost from './components/ui/ConfirmHost.vue'
import ToastHost from './components/ui/ToastHost.vue'
import { auth, initSession } from './composables/auth'

const router = useRouter()
const booting = ref(true)
const retrying = ref(false)

void router.isReady().finally(() => {
  booting.value = false
})

async function retry() {
  retrying.value = true
  await initSession()
  retrying.value = false
  if (auth.state === 'ready') {
    await router.replace({ path: router.currentRoute.value.fullPath, force: true })
  }
}
</script>

<template>
  <div v-if="booting" class="boot" aria-busy="true">
    <span class="boot__mark" aria-hidden="true">V</span>
    <AppSpinner :size="22" label="Загружаем админку" />
  </div>
  <div v-else-if="auth.state === 'error'" class="boot">
    <div class="boot__card" role="alert">
      <AppIcon name="alert" :size="30" class="boot__icon" />
      <h1>Нет связи с сервером</h1>
      <p>{{ auth.error }}</p>
      <p class="muted small">Проверьте интернет. Если связь есть — сервер сайта мог временно не отвечать.</p>
      <AppButton variant="teal" icon="refresh" :loading="retrying" @click="retry">Повторить</AppButton>
    </div>
  </div>
  <RouterView v-else />
  <ToastHost />
  <ConfirmHost />
</template>

<style scoped>
.boot {
  display: grid;
  place-items: center;
  align-content: center;
  gap: 18px;
  min-height: 100dvh;
  padding: 24px 16px;
  color: var(--teal);
}

.boot__mark {
  position: relative;
  display: grid;
  place-items: center;
  width: 48px;
  height: 48px;
  border-radius: 14px;
  background: var(--teal);
  color: #fff;
  font: 800 24px/1 var(--f-display);
}

.boot__mark::after {
  content: '';
  position: absolute;
  right: -4px;
  top: -4px;
  width: 14px;
  height: 14px;
  border-radius: 50%;
  background: var(--sun);
  border: 2px solid var(--soft);
}

.boot__card {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 10px;
  max-width: 420px;
  padding: 32px 24px;
  border: 1px solid var(--line);
  border-radius: var(--r-l);
  background: #fff;
  text-align: center;
  color: var(--text);
}

.boot__card h1 {
  font-size: 22px;
}

.boot__icon {
  color: var(--danger);
}
</style>

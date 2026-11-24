<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ApiError, errorMessage } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { login } from '@/composables/auth'
import { safeRedirect } from '@/navigation'

const route = useRoute()
const router = useRouter()

const email = ref('')
const password = ref('')
const error = ref('')
const limited = ref(false)
const busy = ref(false)
const emailInput = ref<{ focus: () => void }>()

// autofocus срабатывает только при загрузке страницы; после выхода из админки ставим фокус сами.
onMounted(() => emailInput.value?.focus())

async function submit() {
  error.value = ''
  limited.value = false
  if (!email.value.trim() || !password.value) {
    error.value = 'Введите почту и пароль.'
    return
  }
  busy.value = true
  try {
    await login(email.value.trim(), password.value)
    await router.replace(safeRedirect(route.query.redirect))
  } catch (e) {
    limited.value = e instanceof ApiError && e.status === 429
    error.value = errorMessage(e, 'Не удалось войти. Попробуйте ещё раз.')
    if (e instanceof ApiError && e.status === 401) password.value = ''
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="login">
    <div class="login__box">
      <div class="login__brand">
        <span class="login__mark" aria-hidden="true">V</span>
        <span class="login__name">VUF School<span>· админка</span></span>
      </div>

      <form class="login__card" novalidate @submit.prevent="submit">
        <h1>Вход</h1>
        <p class="login__sub">Для сотрудников школы: заявки, преподаватели и тексты сайта.</p>

        <div
          v-if="error"
          class="note login__error"
          :class="limited ? 'note--sun' : 'note--danger'"
          role="alert"
        >
          <AppIcon :name="limited ? 'clock' : 'alert'" />
          <span>{{ error }}</span>
        </div>

        <TextInput
          ref="emailInput"
          v-model="email"
          label="Почта"
          type="email"
          autocomplete="username"
          inputmode="email"
          :spellcheck="false"
          required
        />
        <TextInput
          v-model="password"
          label="Пароль"
          type="password"
          autocomplete="current-password"
          revealable
          required
        />

        <AppButton type="submit" variant="sun" block :loading="busy">Войти</AppButton>
      </form>

      <p class="login__foot">Забыли пароль? Попросите администратора школы задать новый.</p>
    </div>
  </div>
</template>

<style scoped>
.login {
  display: grid;
  place-items: center;
  min-height: 100dvh;
  padding: 32px 16px;
  background:
    radial-gradient(circle at 85% 0%, rgba(255, 213, 74, 0.25), transparent 32%),
    radial-gradient(circle at 0% 100%, rgba(12, 107, 103, 0.12), transparent 40%),
    var(--soft);
}

.login__box {
  width: min(420px, 100%);
}

.login__brand {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 12px;
  margin-bottom: 22px;
}

.login__mark {
  position: relative;
  display: grid;
  place-items: center;
  width: 42px;
  height: 42px;
  border-radius: 12px;
  background: var(--teal);
  color: #fff;
  font: 800 21px/1 var(--f-display);
}

.login__mark::after {
  content: '';
  position: absolute;
  right: -3px;
  top: -3px;
  width: 12px;
  height: 12px;
  border-radius: 50%;
  background: var(--sun);
  border: 2px solid var(--soft);
}

.login__name {
  font: 800 20px/1 var(--f-display);
  color: var(--ink);
}

.login__name span {
  margin-left: 6px;
  font-weight: 500;
  color: var(--muted);
}

.login__card {
  display: flex;
  flex-direction: column;
  gap: 16px;
  padding: 28px;
  border: 1px solid var(--line);
  border-radius: var(--r-l);
  background: #fff;
  box-shadow: var(--sh);
}

.login__card h1 {
  font-size: 26px;
  font-weight: 700;
}

.login__sub {
  margin-top: -8px;
  color: var(--muted);
  font-size: 14.5px;
}

.login__foot {
  margin-top: 18px;
  text-align: center;
  font-size: 13.5px;
  color: var(--muted);
}

@media (max-width: 480px) {
  .login__card {
    padding: 22px 18px;
  }
}
</style>

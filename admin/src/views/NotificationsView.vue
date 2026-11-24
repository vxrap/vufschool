<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { api, errorMessage } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import SaveBar from '@/components/ui/SaveBar.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { confirmAction } from '@/composables/confirm'
import { useUnsavedGuard } from '@/composables/forms'
import { useSettingsPage } from '@/composables/settings'
import { toast } from '@/composables/toast'
import type { TestNotificationResult } from '@/types'

// Раздел только для администратора (маршрут помечен adminOnly).
const { settings, loader, section, anyDirty } = useSettingsPage()
const channels = section(['telegram_chat_ids', 'notify_emails'], 'Настройки уведомлений сохранены')

onMounted(loader.run)

/* ---------- Токен бота: только запись ---------- */

const token = ref('')
const clearing = ref(false)
const tokenSet = computed(() => Boolean(settings.value?.telegram_bot_token_set))
const tokenFromEnv = computed(() => Boolean(settings.value?.telegram_bot_token_from_env))
const dirty = computed(() => channels.dirty || token.value.trim() !== '')

async function save() {
  const value = token.value.trim()
  const ok = await channels.save(value ? { telegram_bot_token: value } : {})
  if (ok) token.value = ''
}

function discard() {
  channels.discard()
  token.value = ''
}

async function clearToken() {
  const ok = await confirmAction({
    title: 'Удалить токен бота?',
    message: 'Уведомления о новых заявках в Telegram перестанут приходить, пока вы не сохраните новый токен.',
    confirmText: 'Удалить токен',
    danger: true,
  })
  if (!ok) return
  clearing.value = true
  try {
    settings.value = await api.settings.update({ clear_telegram_bot_token: true })
    token.value = ''
    toast.success(tokenFromEnv.value ? 'Сохранённый токен удалён (токен из переменной окружения остаётся)' : 'Токен удалён')
  } catch (e) {
    toast.error(errorMessage(e))
  } finally {
    clearing.value = false
  }
}

/* ---------- Тестовое сообщение ---------- */

const testing = ref(false)
const testResult = ref<TestNotificationResult | null>(null)

async function sendTest() {
  testing.value = true
  testResult.value = null
  try {
    testResult.value = await api.settings.testNotification()
    if (testResult.value.ok) toast.success('Тестовое сообщение отправлено')
    else toast.error('Не все сообщения дошли — смотрите подробности ниже')
  } catch (e) {
    toast.error(errorMessage(e))
  } finally {
    testing.value = false
  }
}

useUnsavedGuard(() => anyDirty() || token.value.trim() !== '')
</script>

<template>
  <div class="page page--narrow">
    <PageHeader title="Уведомления" sub="Куда сообщать о новых заявках с сайта: Telegram и/или почта." />

    <PageState :loading="loader.loading.value" :error="loader.error.value" :lines="8" @retry="loader.run">
      <form class="stack stack--lg" @submit.prevent="save">
        <section class="card" aria-labelledby="h-tg">
          <div class="card__head">
            <div>
              <h2 id="h-tg" class="card__title">Telegram-бот</h2>
              <p class="card__sub">Бот присылает в чат каждую новую заявку со ссылкой на её карточку в админке.</p>
            </div>
            <span class="badge" :class="tokenSet ? 'badge--ok' : ''">
              <AppIcon :name="tokenSet ? 'check' : 'close'" :size="14" />{{ tokenSet ? 'токен сохранён' : 'токена нет' }}
            </span>
          </div>
          <div class="stack">
            <p v-if="tokenFromEnv" class="note">
              <AppIcon name="info" />
              <span>
                Токен задан на сервере в переменной окружения <code>TELEGRAM_BOT_TOKEN</code> и используется вместо
                сохранённого здесь. Поменять его можно только в настройках сервера.
              </span>
            </p>
            <TextInput
              v-model="token"
              label="Токен бота"
              type="password"
              revealable
              autocomplete="off"
              mono
              :spellcheck="false"
              :placeholder="tokenSet ? '•••••••• сохранён — введите новый, чтобы заменить' : '123456789:AAH…'"
              hint="Токен не показывается после сохранения. Пустое поле оставляет сохранённый токен как есть."
              :error="channels.error('telegram_bot_token')"
            />
            <div v-if="tokenSet" class="row">
              <AppButton size="sm" variant="danger" icon="trash" :loading="clearing" @click="clearToken">Удалить токен</AppButton>
            </div>
            <TextInput
              v-model="channels.form.telegram_chat_ids"
              label="Chat id"
              mono
              :spellcheck="false"
              autocomplete="off"
              placeholder="-1001234567890"
              hint="До 5 через запятую: личный чат — число, группа — отрицательное число (обычно с -100), канал — @имя."
              :error="channels.error('telegram_chat_ids')"
            />
          </div>
        </section>

        <section class="card" aria-labelledby="h-mail">
          <div class="card__head">
            <h2 id="h-mail" class="card__title">Почта</h2>
          </div>
          <TextInput
            v-model="channels.form.notify_emails"
            label="Почта для уведомлений"
            inputmode="email"
            :spellcheck="false"
            autocomplete="off"
            placeholder="director@example.ru, manager@example.ru"
            hint="До 5 адресов через запятую. Письма уходят, если на сервере настроена отправка почты."
            :error="channels.error('notify_emails')"
          />
        </section>

        <SaveBar :dirty="dirty" :saving="channels.saving" @discard="discard" />
      </form>

      <section class="card test" aria-labelledby="h-test">
        <div class="card__head">
          <div>
            <h2 id="h-test" class="card__title">Проверка</h2>
            <p class="card__sub">Бот отправит короткое тестовое сообщение во все сохранённые чаты.</p>
          </div>
        </div>
        <div class="row">
          <AppButton variant="teal" icon="send" :loading="testing" :disabled="dirty || !tokenSet" @click="sendTest">
            Отправить тестовое сообщение
          </AppButton>
          <span v-if="dirty" class="muted small">Сначала сохраните изменения — проверка идёт по сохранённым настройкам.</span>
          <span v-else-if="!tokenSet" class="muted small">Сначала сохраните токен бота.</span>
        </div>
        <ul v-if="testResult" class="results" aria-live="polite">
          <li v-for="(result, index) in testResult.results" :key="index" class="result" :class="result.ok ? 'is-ok' : 'is-fail'">
            <AppIcon :name="result.ok ? 'check-circle' : 'alert'" :size="18" />
            <span>
              <code v-if="result.chat_id">{{ result.chat_id }}</code>
              {{ result.ok ? '— сообщение отправлено' : `— ${result.error ?? 'не удалось отправить'}` }}
            </span>
          </li>
        </ul>
      </section>

      <section class="card howto" aria-labelledby="h-howto">
        <h2 id="h-howto" class="card__title">Как подключить бота</h2>
        <ol class="howto__steps">
          <li>
            Откройте в Telegram <b>@BotFather</b>, отправьте команду <code>/newbot</code>, придумайте имя и адрес бота.
            В ответ придёт токен вида <code>123456789:AAH…</code> — вставьте его в поле «Токен бота».
          </li>
          <li>
            Добавьте бота в чат, куда должны приходить заявки (например, в общую группу сотрудников). Для личных
            уведомлений просто откройте бота и нажмите «Запустить».
          </li>
          <li>
            Узнайте chat id: напишите в этот чат любое сообщение, затем откройте в браузере
            <code>https://api.telegram.org/bot&lt;токен&gt;/getUpdates</code> и найдите <code>"chat":{"id":…}</code>.
            У групп id отрицательный и обычно начинается с <code>-100</code>.
          </li>
          <li>Вставьте chat id, нажмите «Сохранить», а затем «Отправить тестовое сообщение».</li>
        </ol>
      </section>
    </PageState>
  </div>
</template>

<style scoped>
.test,
.howto {
  margin-top: 24px;
}

.results {
  display: flex;
  flex-direction: column;
  gap: 8px;
  margin-top: 14px;
}

.result {
  display: flex;
  align-items: flex-start;
  gap: 8px;
  padding: 10px 12px;
  border-radius: 10px;
  font-size: 14.5px;
  overflow-wrap: anywhere;
}

.result.is-ok {
  background: var(--ok-50);
  color: var(--ok-ink);
}

.result.is-fail {
  background: var(--danger-50);
  color: var(--danger-2);
}

.result .icon {
  margin-top: 1px;
}

.howto__steps {
  display: grid;
  gap: 10px;
  margin-top: 12px;
  padding-left: 22px;
  list-style: decimal;
  font-size: 14.5px;
}

.howto__steps code {
  white-space: normal;
  overflow-wrap: anywhere;
}
</style>

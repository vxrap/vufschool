<script setup lang="ts">
import { onMounted } from 'vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import SaveBar from '@/components/ui/SaveBar.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { useUnsavedGuard } from '@/composables/forms'
import { useSettingsPage } from '@/composables/settings'

const { loader, section, anyDirty } = useSettingsPage()
const contacts = section(
  ['phone', 'phone_note', 'email', 'telegram_url', 'max_url', 'vk_url', 'legal_name', 'inn', 'ogrn'],
  'Контакты сохранены',
)

onMounted(loader.run)
useUnsavedGuard(anyDirty)

// Адреса держим в скрипте: статичный атрибут со «//» сбивает проверку типов шаблона (vue-tsc).
const HTTPS_PREFIX = 'https://'
const PLACEHOLDERS = {
  telegram: 'https://t.me/+79936055210',
  max: 'https://max.ru/…',
  vk: 'https://vk.com/…',
}
</script>

<template>
  <div class="page page--narrow">
    <PageHeader title="Контакты и реквизиты" sub="Шапка, блок записи, подвал и мобильная панель сайта." />

    <PageState :loading="loader.loading.value" :error="loader.error.value" :lines="8" @retry="loader.run">
      <form class="stack stack--lg" @submit.prevent="contacts.save()">
        <section class="card" aria-labelledby="h-contacts">
          <div class="card__head">
            <h2 id="h-contacts" class="card__title">Как с вами связаться</h2>
          </div>
          <div class="stack">
            <div class="grid-2">
              <TextInput
                v-model="contacts.form.phone"
                label="Телефон"
                type="tel"
                inputmode="tel"
                :maxlength="30"
                required
                placeholder="+7 (993) 605-52-10"
                hint="Как показывать на сайте. Ссылка для звонка соберётся сама."
                :error="contacts.error('phone')"
              />
              <TextInput
                v-model="contacts.form.phone_note"
                label="Подпись под телефоном"
                :maxlength="150"
                placeholder="звонок или любой мессенджер"
                :error="contacts.error('phone_note')"
              />
            </div>
            <TextInput
              v-model="contacts.form.email"
              label="Почта"
              type="email"
              inputmode="email"
              :maxlength="254"
              :spellcheck="false"
              placeholder="vufschool@mail.ru"
              :error="contacts.error('email')"
            />
            <p class="note note--plain">
              <AppIcon name="info" />
              <span>Ссылки — только полные адреса, начинающиеся с <code>{{ HTTPS_PREFIX }}</code>. Пустое поле — кнопка не показывается.</span>
            </p>
            <TextInput
              v-model="contacts.form.telegram_url"
              label="Telegram"
              type="url"
              inputmode="url"
              :maxlength="200"
              :spellcheck="false"
              :placeholder="PLACEHOLDERS.telegram"
              :error="contacts.error('telegram_url')"
            />
            <div class="grid-2">
              <TextInput
                v-model="contacts.form.max_url"
                label="Max"
                type="url"
                inputmode="url"
                :maxlength="200"
                :spellcheck="false"
                :placeholder="PLACEHOLDERS.max"
                :error="contacts.error('max_url')"
              />
              <TextInput
                v-model="contacts.form.vk_url"
                label="ВКонтакте"
                type="url"
                inputmode="url"
                :maxlength="200"
                :spellcheck="false"
                :placeholder="PLACEHOLDERS.vk"
                :error="contacts.error('vk_url')"
              />
            </div>
          </div>
        </section>

        <section class="card" aria-labelledby="h-requisites">
          <div class="card__head">
            <div>
              <h2 id="h-requisites" class="card__title">Реквизиты</h2>
              <p class="card__sub">
                Показываются в подвале и нужны для оферты. Пункт чек-листа выполнен, когда заполнены исполнитель и ИНН.
              </p>
            </div>
          </div>
          <div class="stack">
            <TextInput
              v-model="contacts.form.legal_name"
              label="Исполнитель"
              :maxlength="150"
              placeholder="ИП Иванов Иван Иванович или «Самозанятый Иванов И. И.»"
              :error="contacts.error('legal_name')"
            />
            <div class="grid-2">
              <TextInput
                v-model="contacts.form.inn"
                label="ИНН"
                inputmode="numeric"
                :maxlength="12"
                mono
                placeholder="10 или 12 цифр"
                :error="contacts.error('inn')"
              />
              <TextInput
                v-model="contacts.form.ogrn"
                label="ОГРН / ОГРНИП"
                inputmode="numeric"
                :maxlength="15"
                mono
                placeholder="13 или 15 цифр"
                hint="Самозанятым не нужен — оставьте пустым."
                :error="contacts.error('ogrn')"
              />
            </div>
          </div>
        </section>

        <SaveBar :dirty="contacts.dirty" :saving="contacts.saving" @discard="contacts.discard()" />
      </form>
    </PageState>
  </div>
</template>

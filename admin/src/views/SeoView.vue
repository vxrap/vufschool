<script setup lang="ts">
import { computed, onMounted } from 'vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import SaveBar from '@/components/ui/SaveBar.vue'
import TextArea from '@/components/ui/TextArea.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { isAdmin } from '@/composables/auth'
import { useUnsavedGuard } from '@/composables/forms'
import { useSettingsPage } from '@/composables/settings'

const { loader, section, anyDirty } = useSettingsPage()
// Номер счётчика Метрики меняет только администратор (менеджеру поле не показываем и не отправляем).
const seo = isAdmin.value
  ? section(['seo_title', 'seo_description', 'yandex_metrika_id'], 'SEO сохранено')
  : section(['seo_title', 'seo_description'], 'SEO сохранено')

onMounted(loader.run)
useUnsavedGuard(anyDirty)

const host = computed(() => (typeof window === 'undefined' ? '' : window.location.host))
const metrika = computed({
  get: () => String((seo.form as Record<string, unknown>).yandex_metrika_id ?? ''),
  set: (value: string) => {
    ;(seo.form as Record<string, unknown>).yandex_metrika_id = value
  },
})
</script>

<template>
  <div class="page page--narrow">
    <PageHeader title="SEO" sub="Как сайт выглядит в поиске Яндекса и Google и при отправке ссылки в мессенджер." />

    <PageState :loading="loader.loading.value" :error="loader.error.value" @retry="loader.run">
      <form class="stack stack--lg" @submit.prevent="seo.save()">
        <section class="card" aria-labelledby="h-seo">
          <div class="card__head">
            <h2 id="h-seo" class="card__title">Заголовок и описание</h2>
          </div>
          <div class="stack">
            <TextInput
              v-model="seo.form.seo_title"
              label="Заголовок страницы (title)"
              :maxlength="120"
              counter
              hint="Поиск показывает примерно 60 символов — главное поставьте в начало."
              :error="seo.error('seo_title')"
            />
            <TextArea
              v-model="seo.form.seo_description"
              label="Описание (description)"
              :maxlength="300"
              :rows="3"
              hint="Лучше 140–160 символов: что, для кого, чем отличаетесь."
              :error="seo.error('seo_description')"
            />
            <div class="snippet" aria-label="Пример сниппета в поиске">
              <span class="snippet__label">Примерно так в поиске</span>
              <span class="snippet__url">{{ host }}</span>
              <span class="snippet__title">{{ seo.form.seo_title || 'Заголовок страницы' }}</span>
              <span class="snippet__text">{{ seo.form.seo_description || 'Описание страницы' }}</span>
            </div>
          </div>
        </section>

        <section class="card" aria-labelledby="h-metrika">
          <div class="card__head">
            <h2 id="h-metrika" class="card__title">Яндекс Метрика</h2>
          </div>
          <TextInput
            v-if="isAdmin"
            v-model="metrika"
            label="Номер счётчика"
            inputmode="numeric"
            :maxlength="12"
            mono
            placeholder="например, 98765432"
            hint="Только цифры, из кабинета metrika.yandex.ru. Пусто — счётчик на сайт не ставится."
            :error="seo.error('yandex_metrika_id')"
          />
          <p v-else class="note note--plain">
            <AppIcon name="lock" />
            <span>Номер счётчика Метрики вводит администратор.</span>
          </p>
        </section>

        <SaveBar :dirty="seo.dirty" :saving="seo.saving" @discard="seo.discard()" />
      </form>
    </PageState>
  </div>
</template>

<style scoped>
.snippet {
  display: flex;
  flex-direction: column;
  gap: 2px;
  padding: 14px 16px;
  border: 1px solid var(--line);
  border-radius: 12px;
  background: #fff;
}

.snippet__label {
  margin-bottom: 6px;
  font-size: 12px;
  font-weight: 600;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  color: var(--faint);
}

.snippet__url {
  font-size: 13px;
  color: var(--ok-ink);
}

.snippet__title {
  font-size: 18px;
  line-height: 1.3;
  color: #1a0dab;
  display: -webkit-box;
  -webkit-line-clamp: 1;
  line-clamp: 1;
  -webkit-box-orient: vertical;
  overflow: hidden;
}

.snippet__text {
  font-size: 14px;
  color: var(--text);
  display: -webkit-box;
  -webkit-line-clamp: 2;
  line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
</style>

<script setup lang="ts">
import { computed, shallowRef, watch } from 'vue'
import { api } from '@/api'
import AppIcon from '@/components/ui/AppIcon.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import SaveBar from '@/components/ui/SaveBar.vue'
import TextArea from '@/components/ui/TextArea.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { useForm, useLoad, useUnsavedGuard } from '@/composables/forms'
import { formatDateTime, siteUrl } from '@/format'
import type { LegalPage, PageSlug } from '@/types'

const props = defineProps<{ slug: PageSlug }>()

const TABS: { slug: PageSlug; label: string }[] = [
  { slug: 'privacy', label: 'Политика конфиденциальности' },
  { slug: 'offer', label: 'Договор-оферта' },
]

const page = shallowRef<LegalPage | null>(null)
const { form, dirty, saving, reset, submit, error } = useForm({ title: '', body: '' })

const { loading, error: loadError, notFound, run: reload } = useLoad(
  () => api.pages.get(props.slug),
  (value) => {
    page.value = value
    reset({ title: value.title, body: value.body })
  },
)

watch(() => props.slug, reload, { immediate: true })

// Пометки [[…]] из шаблона: пока они есть, документ считается незаполненным.
// «[» исключена из класса символов: поиск остаётся линейным даже на тексте из сплошных «[».
const placeholders = computed(() => {
  const found = form.value.body.match(/\[\[[^[\]\n]*\]\]/g) ?? []
  const counts = new Map<string, number>()
  for (const item of found) counts.set(item, (counts.get(item) ?? 0) + 1)
  return [...counts.entries()].map(([text, count]) => ({ text, count }))
})
const placeholderTotal = computed(() => placeholders.value.reduce((sum, p) => sum + p.count, 0))
const tooShort = computed(() => form.value.body.trim().length <= 200)
const looksFilled = computed(() => !tooShort.value && !form.value.body.includes('[['))

async function save() {
  const updated = await submit(() => api.pages.update(props.slug, { ...form.value }), 'Документ сохранён')
  if (updated) {
    page.value = updated
    reset({ title: updated.title, body: updated.body })
  }
}

function discard() {
  if (page.value) reset({ title: page.value.title, body: page.value.body })
}

useUnsavedGuard(() => dirty.value)
</script>

<template>
  <div class="page page--narrow">
    <PageHeader title="Документы" sub="Юридические страницы сайта. Ссылки на них — в подвале и у галочки согласия в форме записи." />

    <nav class="doc-tabs" aria-label="Документ">
      <RouterLink
        v-for="tab in TABS"
        :key="tab.slug"
        :to="{ name: 'page', params: { slug: tab.slug } }"
        class="doc-tab"
        :class="{ 'is-active': tab.slug === slug }"
        :aria-current="tab.slug === slug ? 'page' : undefined"
      >
        <AppIcon name="doc" :size="18" />{{ tab.label }}
      </RouterLink>
    </nav>

    <PageState :loading="loading" :error="loadError" :not-found="notFound" back-to="/" :lines="12" @retry="reload">
      <form v-if="page" class="stack stack--lg" @submit.prevent="save">
        <section class="card" aria-labelledby="h-doc">
          <div class="card__head">
            <div>
              <h2 id="h-doc" class="card__title">{{ page.title }}</h2>
              <p class="card__sub">
                {{ page.updated_at ? `Последнее изменение: ${formatDateTime(page.updated_at)}` : 'Ещё не сохранялся' }}
              </p>
            </div>
            <div class="row">
              <span class="badge" :class="page.filled ? 'badge--ok' : 'badge--sun'">
                <AppIcon :name="page.filled ? 'check' : 'alert'" :size="14" />{{ page.filled ? 'заполнен' : 'не заполнен' }}
              </span>
              <a :href="siteUrl(page.url)" target="_blank" rel="noopener" class="btn btn--ghost btn--sm">
                <AppIcon name="external" :size="16" />Открыть на сайте
              </a>
            </div>
          </div>

          <div class="stack">
            <div v-if="placeholderTotal" class="note note--sun">
              <AppIcon name="alert" />
              <div>
                <p>
                  В тексте остались пометки <code>[[…]]</code> ({{ placeholderTotal }}) — замените их своими данными
                  до запуска. Пока они есть, документ считается незаполненным.
                </p>
                <ul class="placeholders">
                  <li v-for="item in placeholders.slice(0, 12)" :key="item.text">
                    <code>{{ item.text }}</code><span v-if="item.count > 1" class="muted"> × {{ item.count }}</span>
                  </li>
                </ul>
              </div>
            </div>
            <p v-else-if="tooShort" class="note note--sun">
              <AppIcon name="alert" />
              <span>Текст слишком короткий — документ будет считаться незаполненным (нужно больше 200 символов).</span>
            </p>
            <p v-else-if="looksFilled && !page.filled" class="note">
              <AppIcon name="check" />
              <span>Пометок не осталось — сохраните, и пункт чек-листа будет выполнен.</span>
            </p>

            <TextInput v-model="form.title" label="Заголовок" :maxlength="120" required :error="error('title')" />
            <TextArea
              v-model="form.body"
              label="Текст"
              :maxlength="100000"
              :rows="24"
              :autosize="false"
              class="doc-body"
              :error="error('body')"
            >
              <template #hint>
                Markdown: <code>## Заголовок</code>, <code>**жирный**</code>, <code>- пункт списка</code>, пустая строка —
                новый абзац. HTML не поддерживается.
              </template>
            </TextArea>
          </div>
        </section>

        <SaveBar :dirty="dirty" :saving="saving" @discard="discard" />
      </form>
    </PageState>
  </div>
</template>

<style scoped>
.doc-tabs {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-bottom: 16px;
}

.doc-tab {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  min-height: 40px;
  padding: 0 14px;
  border: 1.5px solid var(--line);
  border-radius: 10px;
  background: #fff;
  color: var(--text);
  font-weight: 500;
  text-decoration: none;
}

.doc-tab:hover {
  border-color: var(--teal);
  color: var(--ink);
}

.doc-tab.is-active {
  background: var(--teal);
  border-color: var(--teal);
  color: #fff;
}

.placeholders {
  display: flex;
  flex-wrap: wrap;
  gap: 6px 12px;
  margin-top: 8px;
}

.doc-body :deep(textarea) {
  min-height: 420px;
  line-height: 1.6;
  resize: vertical;
}
</style>

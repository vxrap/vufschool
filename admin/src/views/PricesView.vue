<script setup lang="ts">
import { computed, onMounted } from 'vue'
import CheckboxInput from '@/components/ui/CheckboxInput.vue'
import NumberInput from '@/components/ui/NumberInput.vue'
import ObjectListEditor from '@/components/ui/ObjectListEditor.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import SaveBar from '@/components/ui/SaveBar.vue'
import StringListEditor from '@/components/ui/StringListEditor.vue'
import TextArea from '@/components/ui/TextArea.vue'
import TextInput from '@/components/ui/TextInput.vue'
import type { ListField } from '@/components/ui/types'
import { useUnsavedGuard } from '@/composables/forms'
import { useSettingsPage } from '@/composables/settings'
import { formatNumber } from '@/format'
import type { PriceRow } from '@/types'

const { loader, section, anyDirty } = useSettingsPage()
const prices = section(
  [
    'price_individual',
    'price_group',
    'price_from',
    'lesson_duration',
    'group_size',
    'price_included',
    'price_rows',
    'price_note',
  ],
  'Цены сохранены',
)

onMounted(loader.run)
useUnsavedGuard(anyDirty)

const TOKENS = ['{phone}', '{email}', '{price}', '{group_price}', '{duration}', '{group_size}']

const rowFields: ListField<keyof PriceRow & string>[] = [
  { key: 'label', label: 'Строка', maxlength: 60, required: true, placeholder: 'Домашние задания', wide: true },
  { key: 'individual', label: 'Индивидуально', type: 'textarea', maxlength: 160, rows: 2, placeholder: 'да' },
  { key: 'group', label: 'Мини-группа', type: 'textarea', maxlength: 160, rows: 2, placeholder: 'да' },
]

// Числа приходят числами, а пустое поле даёт null — тогда сервер вернёт понятную ошибку.
const individual = computed({
  get: () => prices.form.price_individual as number | null,
  set: (value: number | null) => (prices.form.price_individual = value as number),
})
const group = computed({
  get: () => prices.form.price_group as number | null,
  set: (value: number | null) => (prices.form.price_group = value as number),
})

function priceText(value: number | null | undefined): string {
  if (value === null || value === undefined || Number.isNaN(value)) return '—'
  return `${prices.form.price_from ? 'от ' : ''}${formatNumber(value)} ₽`
}
</script>

<template>
  <div class="page page--narrow">
    <PageHeader title="Цены" sub="Блок «Цены» на сайте, цена в карточках предметов и подстановки в текстах." />

    <PageState :loading="loader.loading.value" :error="loader.error.value" :lines="8" @retry="loader.run">
      <form class="stack stack--lg" @submit.prevent="prices.save()">
        <section class="card" aria-labelledby="h-price">
          <div class="card__head">
            <div>
              <h2 id="h-price" class="card__title">Стоимость занятия</h2>
              <p class="card__sub">
                Сейчас на сайте: {{ priceText(individual) }} индивидуально, {{ priceText(group) }} в группе
                <template v-if="prices.form.lesson_duration">за {{ prices.form.lesson_duration }}</template>.
              </p>
            </div>
          </div>
          <div class="stack">
            <div class="grid-2">
              <NumberInput
                v-model="individual"
                label="Индивидуально"
                suffix="₽"
                :min="0"
                :max="1000000"
                required
                :error="prices.error('price_individual')"
              />
              <NumberInput
                v-model="group"
                label="В мини-группе"
                suffix="₽"
                :min="0"
                :max="1000000"
                required
                :error="prices.error('price_group')"
              />
            </div>
            <CheckboxInput v-model="prices.form.price_from" label="Показывать «от» перед ценой" hint="Например: «от 1 500 ₽»." />
            <div class="grid-2">
              <TextInput
                v-model="prices.form.lesson_duration"
                label="Длительность занятия"
                :maxlength="60"
                placeholder="55–60 минут"
                :error="prices.error('lesson_duration')"
              />
              <TextInput
                v-model="prices.form.group_size"
                label="Размер группы"
                :maxlength="60"
                placeholder="2–4"
                hint="Сколько учеников в мини-группе."
                :error="prices.error('group_size')"
              />
            </div>
          </div>
        </section>

        <section class="card" aria-labelledby="h-included">
          <h2 id="h-included" class="sr-only">Что входит в цену</h2>
          <StringListEditor
            v-model="prices.form.price_included"
            legend="Что входит в цену (список с галочками)"
            :max="6"
            :maxlength="80"
            item-label="Пункт"
            add-label="Добавить пункт"
            placeholder="Домашние задания и проверка"
            :error="prices.error('price_included')"
          />
        </section>

        <section class="card" aria-labelledby="h-rows">
          <h2 id="h-rows" class="sr-only">Сравнение форматов</h2>
          <ObjectListEditor
            v-model="prices.form.price_rows"
            legend="Таблица «Индивидуально или в группе»"
            :fields="rowFields"
            :max="8"
            item-label="Строка"
            add-label="Добавить строку"
            title-key="label"
            :blank="() => ({ label: '', individual: '', group: '' })"
            :error="prices.error('price_rows')"
          >
            <template #hint>Слово <b>«да»</b> в ячейке на сайте превращается в зелёную галочку.</template>
          </ObjectListEditor>
        </section>

        <section class="card" aria-labelledby="h-note">
          <h2 id="h-note" class="sr-only">Примечание</h2>
          <TextArea v-model="prices.form.price_note" label="Примечание под ценами" :maxlength="600" :rows="2" :error="prices.error('price_note')">
            <template #hint>
              Подстановки заменятся на сайте текущими значениями:
              <template v-for="(token, index) in TOKENS" :key="token"><code>{{ token }}</code>{{ index === TOKENS.length - 1 ? '' : ', ' }}</template>.
            </template>
          </TextArea>
        </section>

        <SaveBar :dirty="prices.dirty" :saving="prices.saving" @discard="prices.discard()" />
      </form>
    </PageState>
  </div>
</template>

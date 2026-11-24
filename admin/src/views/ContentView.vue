<script setup lang="ts">
import { onMounted } from 'vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import { ICON_MAP, type IconName } from '@/components/ui/icons'
import MarkedText from '@/components/ui/MarkedText.vue'
import ObjectListEditor from '@/components/ui/ObjectListEditor.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import SectionForm from '@/components/ui/SectionForm.vue'
import StringListEditor from '@/components/ui/StringListEditor.vue'
import TextArea from '@/components/ui/TextArea.vue'
import TextInput from '@/components/ui/TextInput.vue'
import type { ListField } from '@/components/ui/types'
import { useUnsavedGuard } from '@/composables/forms'
import { useSettingsPage } from '@/composables/settings'
import { siteUrl } from '@/format'
import { BENEFIT_ICON_LABELS, BENEFIT_ICONS, GOAL_LABELS, GOALS } from '@/labels'
import type { Benefit, Credential, GoalCard, TitledText } from '@/types'

const { loader, section, anyDirty } = useSettingsPage()

const hero = section(['hero_eyebrow', 'hero_title', 'hero_lead', 'picker_title', 'platforms'], 'Первый экран сохранён')
const creds = section(['credentials'], 'Полоса регалий сохранена')
const goals = section(['goals'], 'Карточки «С чем приходят» сохранены')
const how = section(['steps', 'benefits'], 'Блок «Как проходит» сохранён')
const signup = section(['signup_title', 'signup_text', 'signup_steps'], 'Блок записи сохранён')
const footer = section(['footer_text'], 'Подвал сохранён')

onMounted(loader.run)
useUnsavedGuard(anyDirty)

const NAV = [
  { id: 'sec-hero', label: 'Первый экран' },
  { id: 'sec-creds', label: 'Регалии' },
  { id: 'sec-goals', label: 'С чем приходят' },
  { id: 'sec-how', label: 'Как проходит' },
  { id: 'sec-signup', label: 'Блок записи' },
  { id: 'sec-footer', label: 'Подвал' },
]

function jump(id: string) {
  const el = document.getElementById(id)
  el?.scrollIntoView({ behavior: 'smooth', block: 'start' })
  el?.querySelector<HTMLElement>('input, textarea, select')?.focus({ preventScroll: true })
}

const credentialFields: ListField<keyof Credential & string>[] = [
  { key: 'title', label: 'Регалия', maxlength: 120, required: true, placeholder: 'Победитель регионального этапа ВсОШ по математике', wide: true },
  { key: 'caption', label: 'Подпись', maxlength: 80, placeholder: 'Артём Филимонов', wide: true },
]

const goalOptions = [{ value: '', label: '— без предвыбора —' }, ...GOALS.map((g) => ({ value: g, label: GOAL_LABELS[g] }))]
const goalFields: ListField<keyof GoalCard & string>[] = [
  { key: 'tag', label: 'Метка', maxlength: 40, placeholder: '9 класс' },
  {
    key: 'goal',
    label: 'Цель в форме записи',
    type: 'select',
    options: goalOptions,
    hint: 'Кнопка «Записаться» на карточке сразу выберет эту цель.',
  },
  { key: 'title', label: 'Заголовок', maxlength: 80, required: true, placeholder: 'Впереди ОГЭ', wide: true },
  { key: 'text', label: 'Текст', type: 'textarea', maxlength: 300, rows: 2 },
]

const stepFields: ListField<keyof TitledText & string>[] = [
  { key: 'title', label: 'Шаг', maxlength: 60, required: true, placeholder: 'Первое занятие', wide: true },
  { key: 'text', label: 'Пояснение', type: 'textarea', maxlength: 200, rows: 2 },
]

const iconOptions = BENEFIT_ICONS.map((icon) => ({ value: icon, label: BENEFIT_ICON_LABELS[icon] ?? icon }))
const benefitFields: ListField<keyof Benefit & string>[] = [
  { key: 'icon', label: 'Значок', type: 'select', options: iconOptions },
  { key: 'title', label: 'Заголовок', maxlength: 60, required: true, placeholder: 'Личный кабинет' },
  { key: 'text', label: 'Текст', type: 'textarea', maxlength: 200, rows: 2 },
]

function iconName(value: string): IconName {
  return value in ICON_MAP ? (value as IconName) : 'check'
}
</script>

<template>
  <div class="page page--narrow">
    <PageHeader title="Главная страница" sub="Тексты и списки лендинга. Каждый раздел сохраняется отдельно.">
      <a :href="siteUrl('/')" target="_blank" rel="noopener" class="btn btn--ghost">
        <AppIcon name="external" :size="18" />Открыть сайт
      </a>
    </PageHeader>

    <nav class="jump" aria-label="Разделы страницы">
      <button v-for="item in NAV" :key="item.id" type="button" class="jump__item" @click="jump(item.id)">{{ item.label }}</button>
    </nav>

    <PageState :loading="loader.loading.value" :error="loader.error.value" :lines="10" @retry="loader.run">
      <div class="stack stack--lg">
        <SectionForm
          id="sec-hero"
          title="Первый экран"
          sub="Надзаголовок, заголовок, подзаголовок и подбор преподавателя."
          :dirty="hero.dirty"
          :saving="hero.saving"
          @save="hero.save()"
          @discard="hero.discard()"
        >
          <TextInput v-model="hero.form.hero_eyebrow" label="Надзаголовок" :maxlength="120" counter :error="hero.error('hero_eyebrow')" />
          <TextInput
            v-model="hero.form.hero_title"
            label="Заголовок"
            :maxlength="140"
            counter
            required
            hint="Слово в **двойных звёздочках** выделяется жёлтым маркером."
            :error="hero.error('hero_title')"
          />
          <p v-if="hero.form.hero_title" class="preview">
            <span class="preview__label">Так будет на сайте:</span>
            <span class="preview__title"><MarkedText :text="hero.form.hero_title" mode="mark" /></span>
          </p>
          <TextArea v-model="hero.form.hero_lead" label="Подзаголовок" :maxlength="600" :rows="3" :error="hero.error('hero_lead')" />
          <div class="grid-2">
            <TextInput
              v-model="hero.form.picker_title"
              label="Заголовок подбора"
              :maxlength="120"
              :error="hero.error('picker_title')"
            />
            <TextInput
              v-model="hero.form.platforms"
              label="Платформы"
              :maxlength="60"
              placeholder="Zoom или Яндекс Телемост"
              :error="hero.error('platforms')"
            />
          </div>
        </SectionForm>

        <SectionForm
          id="sec-creds"
          title="Полоса регалий"
          sub="Тёмная полоса под первым экраном: главные достижения преподавателей."
          :dirty="creds.dirty"
          :saving="creds.saving"
          @save="creds.save()"
          @discard="creds.discard()"
        >
          <ObjectListEditor
            v-model="creds.form.credentials"
            legend="Регалии"
            :fields="credentialFields"
            :max="8"
            item-label="Регалия"
            add-label="Добавить регалию"
            title-key="title"
            :blank="() => ({ title: '', caption: '' })"
            hint="Лучше всего смотрятся четыре."
            :error="creds.error('credentials')"
          />
        </SectionForm>

        <SectionForm
          id="sec-goals"
          title="С чем приходят"
          sub="Карточки с типичными запросами родителей."
          :dirty="goals.dirty"
          :saving="goals.saving"
          @save="goals.save()"
          @discard="goals.discard()"
        >
          <ObjectListEditor
            v-model="goals.form.goals"
            legend="Карточки"
            :fields="goalFields"
            :max="8"
            item-label="Карточка"
            add-label="Добавить карточку"
            title-key="title"
            :blank="() => ({ tag: '', title: '', text: '', goal: '' })"
            :error="goals.error('goals')"
          />
        </SectionForm>

        <SectionForm
          id="sec-how"
          title="Как проходит"
          sub="Шаги от заявки до регулярных уроков и блок «Что получает родитель»."
          :dirty="how.dirty"
          :saving="how.saving"
          @save="how.save()"
          @discard="how.discard()"
        >
          <ObjectListEditor
            v-model="how.form.steps"
            legend="Шаги (нумеруются автоматически)"
            :fields="stepFields"
            :max="6"
            item-label="Шаг"
            add-label="Добавить шаг"
            title-key="title"
            :blank="() => ({ title: '', text: '' })"
            :error="how.error('steps')"
          />
          <ObjectListEditor
            v-model="how.form.benefits"
            legend="Что получает родитель"
            :fields="benefitFields"
            :max="6"
            item-label="Пункт"
            add-label="Добавить пункт"
            title-key="title"
            :blank="() => ({ icon: 'check', title: '', text: '' })"
            :error="how.error('benefits')"
          >
            <template #preview="{ value }">
              <AppIcon :name="iconName(value)" :size="22" />
            </template>
          </ObjectListEditor>
        </SectionForm>

        <SectionForm
          id="sec-signup"
          title="Блок записи"
          sub="Текст рядом с формой записи и шаги «что будет после заявки»."
          :dirty="signup.dirty"
          :saving="signup.saving"
          @save="signup.save()"
          @discard="signup.discard()"
        >
          <TextInput v-model="signup.form.signup_title" label="Заголовок" :maxlength="120" counter :error="signup.error('signup_title')" />
          <TextArea v-model="signup.form.signup_text" label="Текст" :maxlength="600" :rows="2" :error="signup.error('signup_text')" />
          <StringListEditor
            v-model="signup.form.signup_steps"
            legend="Что будет после заявки"
            :max="5"
            :maxlength="120"
            item-label="Шаг"
            add-label="Добавить шаг"
            :error="signup.error('signup_steps')"
          />
        </SectionForm>

        <SectionForm
          id="sec-footer"
          title="Подвал"
          :dirty="footer.dirty"
          :saving="footer.saving"
          @save="footer.save()"
          @discard="footer.discard()"
        >
          <TextArea v-model="footer.form.footer_text" label="Текст в подвале" :maxlength="600" :rows="2" :error="footer.error('footer_text')" />
        </SectionForm>
      </div>
    </PageState>
  </div>
</template>

<style scoped>
.jump {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  margin-bottom: 16px;
}

.jump__item {
  min-height: 36px;
  padding: 0 12px;
  border: 1.5px solid var(--line);
  border-radius: 999px;
  background: #fff;
  font-size: 14px;
  font-weight: 500;
  color: var(--text);
}

.jump__item:hover {
  border-color: var(--teal);
  color: var(--teal);
}

.preview {
  display: flex;
  flex-direction: column;
  gap: 4px;
  padding: 14px 16px;
  border-radius: 12px;
  background: var(--soft);
}

.preview__label {
  font-size: 12.5px;
  font-weight: 600;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  color: var(--muted);
}

.preview__title {
  font: 800 26px/1.15 var(--f-display);
  color: var(--ink);
  letter-spacing: -0.02em;
  overflow-wrap: anywhere;
}

@media (max-width: 640px) {
  .jump {
    flex-wrap: nowrap;
    overflow-x: auto;
    margin: 0 -16px 14px;
    padding: 0 16px 4px;
  }

  .jump__item {
    flex: none;
  }

  .preview__title {
    font-size: 21px;
  }
}
</style>

<script setup lang="ts">
import { computed, onMounted } from 'vue'
import { api } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import EmptyState from '@/components/ui/EmptyState.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import ReorderButtons from '@/components/ui/ReorderButtons.vue'
import SwitchToggle from '@/components/ui/SwitchToggle.vue'
import { loadTeachers, setSubjectsCache, teachersCache } from '@/composables/catalog'
import { useOrderedList } from '@/composables/orderedList'
import { countLabel } from '@/format'

const {
  items: subjects,
  loading,
  error: loadError,
  reload,
  move,
  togglePublished,
  publishing,
} = useOrderedList({
  load: () => api.subjects.list(),
  reorder: (ids) => api.subjects.reorder(ids),
  setPublished: (id, published) => api.subjects.update(id, { published }),
  onChange: setSubjectsCache,
  publishedText: (s) => (s.published ? `${s.name} — показывается на сайте` : `${s.name} — скрыт с сайта`),
})

onMounted(() => {
  void reload()
  void loadTeachers().catch(() => undefined)
})

const teacherNames = computed(() => new Map((teachersCache.value ?? []).map((t) => [t.id, t.name])))
</script>

<template>
  <div class="page">
    <PageHeader title="Предметы" sub="Вкладки блока «Предметы» на сайте и список предметов в форме записи — в этом порядке.">
      <AppButton :to="{ name: 'subject-new' }" variant="sun" icon="plus">Добавить</AppButton>
    </PageHeader>

    <PageState :loading="loading" :error="loadError" @retry="reload">
      <EmptyState v-if="!subjects.length" icon="book" title="Предметов пока нет" text="Добавьте предметы — они появятся на сайте и в форме записи.">
        <AppButton :to="{ name: 'subject-new' }" variant="sun" icon="plus">Добавить предмет</AppButton>
      </EmptyState>

      <ul v-else class="items">
        <li v-for="(subject, index) in subjects" :key="subject.id" class="item item--plain" :class="{ 'is-hidden': !subject.published }">
          <div class="item__main">
            <RouterLink :to="{ name: 'subject', params: { id: subject.id } }" class="item__title">{{ subject.name }}</RouterLink>
            <p class="item__sub">
              Вкладка: «{{ subject.tab_label || subject.name }}» · код <code>{{ subject.key }}</code> ·
              {{ countLabel(subject.topics.length, ['тема', 'темы', 'тем']) }}
            </p>
            <div class="item__tags">
              <span v-for="id in subject.teacher_ids" :key="id" class="pill">{{ teacherNames.get(id) ?? `преподаватель №${id}` }}</span>
              <span v-if="!subject.teacher_ids.length" class="pill pill--muted">нет преподавателей</span>
              <span v-if="!subject.published" class="pill pill--muted">скрыт</span>
            </div>
          </div>
          <div class="item__tools">
            <SwitchToggle
              :model-value="subject.published"
              label="На сайте"
              :aria-label="`Показывать на сайте: ${subject.name}`"
              :busy="publishing.includes(subject.id)"
              @update:model-value="togglePublished(subject)"
            />
            <ReorderButtons
              :index="index"
              :count="subjects.length"
              :item-key="subject.id"
              :label="subject.name"
              @move="move(index, $event)"
            />
            <AppButton :to="{ name: 'subject', params: { id: subject.id } }" size="sm" icon="pen">Изменить</AppButton>
          </div>
        </li>
      </ul>
    </PageState>
  </div>
</template>

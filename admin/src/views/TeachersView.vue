<script setup lang="ts">
import { computed, onMounted } from 'vue'
import { api } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import EmptyState from '@/components/ui/EmptyState.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import ReorderButtons from '@/components/ui/ReorderButtons.vue'
import SwitchToggle from '@/components/ui/SwitchToggle.vue'
import { loadSubjects, setTeachersCache, subjectsCache } from '@/composables/catalog'
import { useOrderedList } from '@/composables/orderedList'
import { initials } from '@/format'

const {
  items: teachers,
  loading,
  error: loadError,
  reload,
  move,
  togglePublished,
  publishing,
} = useOrderedList({
  load: () => api.teachers.list(),
  reorder: (ids) => api.teachers.reorder(ids),
  setPublished: (id, published) => api.teachers.update(id, { published }),
  onChange: setTeachersCache,
  publishedText: (t) => (t.published ? `${t.name} — показывается на сайте` : `${t.name} — скрыт с сайта`),
})

onMounted(() => {
  void reload()
  void loadSubjects().catch(() => undefined)
})

const subjectNames = computed(() => new Map((subjectsCache.value ?? []).map((s) => [s.id, s.name])))
const withoutPhoto = computed(() => teachers.value.filter((t) => t.published && !t.photo).length)
</script>

<template>
  <div class="page">
    <PageHeader title="Преподаватели" sub="Карточки блока «Преподаватели» на сайте — в этом порядке.">
      <AppButton :to="{ name: 'teacher-new' }" variant="sun" icon="plus">Добавить</AppButton>
    </PageHeader>

    <PageState :loading="loading" :error="loadError" @retry="reload">
      <EmptyState
        v-if="!teachers.length"
        icon="teacher"
        title="Преподавателей пока нет"
        text="Добавьте первого: имя, предметы, три главных факта и фото."
      >
        <AppButton :to="{ name: 'teacher-new' }" variant="sun" icon="plus">Добавить преподавателя</AppButton>
      </EmptyState>

      <template v-else>
        <p v-if="withoutPhoto" class="note note--sun list-note">
          <AppIcon name="cam" />
          <span>
            Без фото: {{ withoutPhoto }}. На сайте вместо фото видны инициалы — загрузите портреты перед запуском.
          </span>
        </p>

        <ul class="items">
          <li v-for="(teacher, index) in teachers" :key="teacher.id" class="item" :class="{ 'is-hidden': !teacher.published }">
            <span class="avatar" :class="{ 'avatar--empty': !teacher.photo }">
              <img v-if="teacher.photo" :src="teacher.photo.thumb" alt="" width="52" height="52" loading="lazy" />
              <span v-else aria-hidden="true">{{ teacher.initials || initials(teacher.name) }}</span>
            </span>
            <div class="item__main">
              <RouterLink :to="{ name: 'teacher', params: { id: teacher.id } }" class="item__title">{{ teacher.name }}</RouterLink>
              <div class="item__tags">
                <span v-for="id in teacher.subject_ids" :key="id" class="pill">{{ subjectNames.get(id) ?? `предмет №${id}` }}</span>
                <span v-if="!teacher.subject_ids.length" class="pill pill--muted">предметы не выбраны</span>
                <span v-if="!teacher.photo" class="pill pill--muted">нет фото</span>
                <span v-if="!teacher.published" class="pill pill--muted">скрыт</span>
              </div>
            </div>
            <div class="item__tools">
              <SwitchToggle
                :model-value="teacher.published"
                label="На сайте"
                :aria-label="`Показывать на сайте: ${teacher.name}`"
                :busy="publishing.includes(teacher.id)"
                @update:model-value="togglePublished(teacher)"
              />
              <ReorderButtons
                :index="index"
                :count="teachers.length"
                :item-key="teacher.id"
                :label="teacher.name"
                @move="move(index, $event)"
              />
              <AppButton :to="{ name: 'teacher', params: { id: teacher.id } }" size="sm" icon="pen">Изменить</AppButton>
            </div>
          </li>
        </ul>
      </template>
    </PageState>
  </div>
</template>

<style scoped>
.list-note {
  margin-bottom: 12px;
}

.avatar {
  display: grid;
  place-items: center;
  width: 52px;
  height: 52px;
  border-radius: 14px;
  overflow: hidden;
  background: linear-gradient(160deg, var(--teal-50), #cfe6e2);
  color: var(--teal-2);
  font: 800 17px/1 var(--f-display);
}

.avatar img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}
</style>

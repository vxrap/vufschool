<script setup lang="ts">
import AppButton from './AppButton.vue'
import AppIcon from './AppIcon.vue'

// Состояния страницы: загрузка (скелет), ошибка с повтором, «не найдено». Иначе — содержимое.
withDefaults(
  defineProps<{
    loading: boolean
    error?: string
    notFound?: boolean
    /** Куда вести из «не найдено». */
    backTo?: string
    backLabel?: string
    lines?: number
  }>(),
  { error: '', notFound: false, backTo: '/', backLabel: 'На главную админки', lines: 4 },
)

defineEmits<{ retry: [] }>()
</script>

<template>
  <div v-if="loading" class="state-loading" aria-busy="true">
    <span class="sr-only" role="status">Загружаем…</span>
    <div class="card state-skeleton" aria-hidden="true">
      <span class="skeleton state-skeleton__title" />
      <span v-for="n in lines" :key="n" class="skeleton state-skeleton__line" />
    </div>
  </div>
  <div v-else-if="notFound" class="state-error card">
    <AppIcon name="search" :size="28" class="state-error__icon" />
    <p class="state-error__title">Не нашли такую запись</p>
    <p class="muted">Возможно, её уже удалили или в адресе опечатка.</p>
    <AppButton :to="backTo" variant="ghost" icon="arrow-left">{{ backLabel }}</AppButton>
  </div>
  <div v-else-if="error" class="state-error card" role="alert">
    <AppIcon name="alert" :size="28" class="state-error__icon state-error__icon--danger" />
    <p class="state-error__title">Не удалось загрузить данные</p>
    <p class="muted">{{ error }}</p>
    <AppButton variant="teal" icon="refresh" @click="$emit('retry')">Повторить</AppButton>
  </div>
  <slot v-else />
</template>

<style scoped>
.state-skeleton {
  display: flex;
  flex-direction: column;
  gap: 14px;
  padding: 24px;
}

.state-skeleton__title {
  width: 40%;
  height: 22px;
}

.state-skeleton__line {
  height: 14px;
}

.state-skeleton__line:nth-child(odd) {
  width: 92%;
}

.state-skeleton__line:nth-child(3n) {
  width: 70%;
}

.state-error {
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  gap: 10px;
  padding: 40px 20px;
}

.state-error__icon {
  color: var(--teal);
}

.state-error__icon--danger {
  color: var(--danger);
}

.state-error__title {
  font-family: var(--f-display);
  font-size: 18px;
  font-weight: 700;
  color: var(--ink);
}
</style>

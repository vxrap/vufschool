<script setup lang="ts">
import AppIcon from './AppIcon.vue'

// Кнопки «выше / ниже». data-reorder помогает вернуть фокус на кнопку после перестановки.
defineProps<{ index: number; count: number; label: string; itemKey: string | number; disabled?: boolean }>()
defineEmits<{ move: [delta: -1 | 1] }>()
</script>

<template>
  <div class="reorder" role="group" :aria-label="`Порядок: ${label}`">
    <button
      type="button"
      class="reorder__btn"
      :data-reorder="`${itemKey}:up`"
      :disabled="disabled || index === 0"
      :aria-label="`Поднять выше: ${label}`"
      title="Выше"
      @click="$emit('move', -1)"
    >
      <AppIcon name="arrow-up" :size="18" />
    </button>
    <button
      type="button"
      class="reorder__btn"
      :data-reorder="`${itemKey}:down`"
      :disabled="disabled || index === count - 1"
      :aria-label="`Опустить ниже: ${label}`"
      title="Ниже"
      @click="$emit('move', 1)"
    >
      <AppIcon name="arrow-down" :size="18" />
    </button>
  </div>
</template>

<style scoped>
.reorder {
  display: inline-flex;
  gap: 4px;
}

.reorder__btn {
  display: grid;
  place-items: center;
  width: 36px;
  height: 36px;
  border: 1.5px solid var(--line);
  border-radius: 9px;
  background: #fff;
  color: var(--muted);
}

.reorder__btn:hover:not(:disabled) {
  border-color: var(--teal);
  color: var(--teal);
}

.reorder__btn:disabled {
  opacity: 0.35;
  cursor: default;
}

@media (pointer: coarse) {
  .reorder__btn {
    width: 42px;
    height: 42px;
  }
}
</style>

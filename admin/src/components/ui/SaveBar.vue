<script setup lang="ts">
import AppButton from './AppButton.vue'
import AppIcon from './AppIcon.vue'

// Закреплённая снизу панель сохранения для длинных форм. Ставится внутрь <form @submit.prevent>:
// кнопка «Сохранить» — type="submit", поэтому Enter в однострочном поле тоже сохраняет.
withDefaults(
  defineProps<{
    dirty: boolean
    saving: boolean
    saveLabel?: string
    /** Можно сохранять без изменений (новая запись). */
    alwaysEnabled?: boolean
    hideDiscard?: boolean
  }>(),
  { saveLabel: 'Сохранить', alwaysEnabled: false, hideDiscard: false },
)

defineEmits<{ discard: [] }>()
</script>

<template>
  <div class="savebar" :class="{ 'is-dirty': dirty }">
    <p class="savebar__status" aria-live="polite">
      <template v-if="dirty"><AppIcon name="dot" :size="14" class="savebar__dot" />Есть несохранённые изменения</template>
      <template v-else-if="!alwaysEnabled"><AppIcon name="check" :size="16" class="savebar__ok" />Все изменения сохранены</template>
    </p>
    <div class="savebar__actions">
      <slot />
      <AppButton v-if="dirty && !hideDiscard" variant="quiet" :disabled="saving" @click="$emit('discard')">Отменить</AppButton>
      <AppButton variant="sun" type="submit" icon="check" :loading="saving" :disabled="!dirty && !alwaysEnabled">
        {{ saveLabel }}
      </AppButton>
    </div>
  </div>
</template>

<style scoped>
.savebar {
  position: sticky;
  bottom: 12px;
  z-index: 20;
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 10px 16px;
  margin-top: 24px;
  padding: 10px 12px 10px 18px;
  border: 1px solid var(--line);
  border-radius: 14px;
  background: rgba(255, 255, 255, 0.96);
  box-shadow: var(--sh);
  backdrop-filter: blur(8px);
}

.savebar.is-dirty {
  border-color: #f0d77a;
}

.savebar__status {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 14px;
  color: var(--muted);
}

.savebar__dot {
  color: var(--sun-2);
}

.savebar__ok {
  color: var(--ok);
}

.savebar__actions {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-left: auto;
}

@media (max-width: 640px) {
  .savebar {
    bottom: 8px;
    padding: 10px;
  }

  .savebar__status {
    width: 100%;
    font-size: 13px;
  }

  .savebar__actions {
    width: 100%;
  }

  .savebar__actions :deep(.btn--sun) {
    flex: 1;
  }
}
</style>

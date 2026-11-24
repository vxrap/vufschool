<script setup lang="ts">
import { nextTick, onBeforeUnmount, onMounted, ref, useId, watch } from 'vue'
import AppIcon from './AppIcon.vue'

// Модальное окно на нативном <dialog>: ловушка фокуса, Esc, возврат фокуса и верхний слой — силами браузера.
const props = withDefaults(
  defineProps<{
    open: boolean
    title: string
    description?: string
    size?: 'sm' | 'md' | 'lg'
    /** Закрывать по клику на подложку (для диалогов без ввода). */
    dismissible?: boolean
    /** Обернуть содержимое в <form>: Enter в поле отправляет форму (событие submit). */
    form?: boolean
  }>(),
  { description: undefined, size: 'md', dismissible: false, form: false },
)

const emit = defineEmits<{ close: []; submit: [] }>()
const dialog = ref<HTMLDialogElement>()
const titleId = `m-${useId()}`

function sync() {
  const el = dialog.value
  if (!el) return
  if (props.open && !el.open) el.showModal()
  if (!props.open && el.open) el.close()
}

watch(() => props.open, sync, { flush: 'post' })
onMounted(sync)
onBeforeUnmount(() => {
  if (dialog.value?.open) dialog.value.close()
})

// Esc: решает родитель (например, спросить про несохранённые изменения).
function onCancel(event: Event) {
  event.preventDefault()
  emit('close')
}

// Браузер может закрыть диалог сам (повторный Esc) — сообщаем родителю и при необходимости открываем снова.
function onNativeClose() {
  if (!props.open) return
  emit('close')
  void nextTick(() => sync())
}

let pressedOnBackdrop = false
function onPointerDown(event: PointerEvent) {
  pressedOnBackdrop = event.target === dialog.value
}
function onClick(event: MouseEvent) {
  if (props.dismissible && pressedOnBackdrop && event.target === dialog.value) emit('close')
  pressedOnBackdrop = false
}
</script>

<template>
  <dialog
    ref="dialog"
    class="modal"
    :class="`modal--${size}`"
    :aria-labelledby="titleId"
    @cancel="onCancel"
    @close="onNativeClose"
    @pointerdown="onPointerDown"
    @click="onClick"
  >
    <component :is="form ? 'form' : 'div'" class="modal__box" @submit.prevent="emit('submit')">
      <header class="modal__head">
        <div class="modal__titles">
          <h2 :id="titleId" class="modal__title">{{ title }}</h2>
          <p v-if="description" class="modal__desc">{{ description }}</p>
        </div>
        <button type="button" class="modal__close" aria-label="Закрыть" title="Закрыть" @click="emit('close')">
          <AppIcon name="close" />
        </button>
      </header>
      <div class="modal__body">
        <slot v-if="open" />
      </div>
      <footer v-if="$slots.footer" class="modal__foot">
        <slot name="footer" />
      </footer>
    </component>
  </dialog>
</template>

<style scoped>
.modal {
  width: min(560px, calc(100vw - 24px));
  max-width: none;
  max-height: calc(100dvh - 32px);
  padding: 0;
  border: 0;
  border-radius: var(--r-l);
  background: #fff;
  color: var(--text);
  box-shadow: 0 30px 80px -20px rgba(15, 42, 54, 0.45);
  overflow: hidden;
}

.modal--sm {
  width: min(440px, calc(100vw - 24px));
}

.modal--lg {
  width: min(760px, calc(100vw - 24px));
}

.modal::backdrop {
  background: rgba(15, 42, 54, 0.45);
}

.modal[open] {
  display: flex;
}

.modal__box {
  display: flex;
  flex-direction: column;
  width: 100%;
  max-height: calc(100dvh - 32px);
}

.modal__head {
  display: flex;
  align-items: flex-start;
  gap: 16px;
  padding: 20px 22px 12px;
}

.modal__titles {
  flex: 1;
  min-width: 0;
}

.modal__title {
  font-size: 20px;
  font-weight: 700;
}

.modal__desc {
  margin-top: 6px;
  font-size: 14px;
  color: var(--muted);
}

.modal__close {
  display: grid;
  place-items: center;
  flex: none;
  width: 40px;
  height: 40px;
  margin: -6px -8px 0 0;
  border: 0;
  border-radius: 10px;
  background: transparent;
  color: var(--muted);
}

.modal__close:hover {
  background: var(--soft);
  color: var(--ink);
}

.modal__body {
  flex: 1 1 auto;
  overflow-y: auto;
  padding: 8px 22px 22px;
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.modal__foot {
  display: flex;
  flex-wrap: wrap;
  justify-content: flex-end;
  gap: 10px;
  padding: 14px 22px;
  border-top: 1px solid var(--line);
  background: var(--soft-2);
}

@media (max-width: 560px) {
  .modal {
    width: 100vw;
    max-height: calc(100dvh - 24px);
    margin: auto 0 0;
    border-radius: 20px 20px 0 0;
  }

  .modal__box {
    max-height: calc(100dvh - 24px);
  }

  .modal__head {
    padding: 18px 16px 10px;
  }

  .modal__body {
    padding: 6px 16px 18px;
  }

  .modal__foot {
    padding: 12px 16px calc(12px + env(safe-area-inset-bottom, 0px));
  }

  .modal__foot :deep(.btn) {
    flex: 1 1 auto;
  }
}
</style>

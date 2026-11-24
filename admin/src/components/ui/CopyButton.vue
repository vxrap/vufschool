<script setup lang="ts">
import { onBeforeUnmount, ref } from 'vue'
import { toast } from '@/composables/toast'
import AppIcon from './AppIcon.vue'

const props = withDefaults(defineProps<{ text: string; label?: string; compact?: boolean }>(), {
  label: 'Скопировать',
  compact: false,
})

const copied = ref(false)
let timer: ReturnType<typeof setTimeout> | undefined

async function writeText(text: string): Promise<boolean> {
  try {
    await navigator.clipboard.writeText(text)
    return true
  } catch {
    // Запасной путь (например, http без secure context): временное поле и execCommand.
    const area = document.createElement('textarea')
    area.value = text
    area.setAttribute('readonly', '')
    area.className = 'sr-only'
    document.body.appendChild(area)
    area.select()
    let ok = false
    try {
      ok = document.execCommand('copy')
    } catch {
      ok = false
    }
    area.remove()
    return ok
  }
}

async function copy() {
  if (await writeText(props.text)) {
    copied.value = true
    clearTimeout(timer)
    timer = setTimeout(() => (copied.value = false), 2000)
  } else {
    toast.error('Не получилось скопировать — выделите текст вручную.')
  }
}

onBeforeUnmount(() => clearTimeout(timer))
</script>

<template>
  <button
    type="button"
    class="btn btn--ghost"
    :class="{ 'btn--sm': compact, 'is-copied': copied }"
    :aria-label="compact ? label : undefined"
    :title="label"
    @click="copy"
  >
    <AppIcon :name="copied ? 'check' : 'copy'" :size="18" />
    <span v-if="!compact">{{ copied ? 'Скопировано' : label }}</span>
    <span v-else class="sr-only" aria-live="polite">{{ copied ? 'Скопировано' : '' }}</span>
  </button>
</template>

<style scoped>
.is-copied {
  border-color: var(--ok);
  color: var(--ok-ink);
}
</style>

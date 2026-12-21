package com.example.selenium_operator

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityNodeInfo

class SeleniumAccessibilityService : AccessibilityService() {
    companion object { var instance: SeleniumAccessibilityService? = null }

    override fun onServiceConnected() { super.onServiceConnected(); instance = this }
    override fun onAccessibilityEvent(event: android.view.accessibility.AccessibilityEvent?) {}
    override fun onInterrupt() {}
    override fun onDestroy() { if (instance === this) instance = null; super.onDestroy() }

    fun performBack(): Boolean = performGlobalAction(GLOBAL_ACTION_BACK)

    fun tapVisibleText(target: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val node = findText(root, target) ?: return false
        val clickable = clickableAncestor(node) ?: node
        return clickable.performAction(AccessibilityNodeInfo.ACTION_CLICK)
    }

    fun typeIntoFocusedField(value: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val field = findEditable(root) ?: return false
        val args = android.os.Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, value)
        }
        return field.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)
    }

    fun scroll(direction: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val node = findScrollable(root) ?: return false
        val action = if (direction == "backward") AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD
                     else AccessibilityNodeInfo.ACTION_SCROLL_FORWARD
        return node.performAction(action)
    }

    private fun findText(node: AccessibilityNodeInfo, target: String): AccessibilityNodeInfo? {
        val own = node.text?.toString() ?: node.contentDescription?.toString() ?: ""
        if (own.contains(target, ignoreCase = true) && node.isVisibleToUser && node.isEnabled) return node
        for (i in 0 until node.childCount) {
            val found = node.getChild(i)?.let { findText(it, target) }
            if (found != null) return found
        }
        return null
    }

    private fun findEditable(node: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        if (node.isVisibleToUser && node.isEnabled && node.isEditable && node.isFocused) return node
        for (i in 0 until node.childCount) {
            val found = node.getChild(i)?.let { findEditable(it) }
            if (found != null) return found
        }
        if (node.isVisibleToUser && node.isEnabled && node.isEditable) return node
        return null
    }

    private fun findScrollable(node: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        if (node.isVisibleToUser && node.isEnabled && node.isScrollable) return node
        for (i in 0 until node.childCount) {
            val found = node.getChild(i)?.let { findScrollable(it) }
            if (found != null) return found
        }
        return null
    }

    private fun clickableAncestor(node: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        var current: AccessibilityNodeInfo? = node
        while (current != null) {
            if (current.isClickable && current.isEnabled) return current
            current = current.parent
        }
        return null
    }
}

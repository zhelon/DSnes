package com.sebappz.dsnes

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Same cases as `CheatCode.normalize` in test/cheats_test.dart. */
class CheatStoreTest {
    @Test
    fun normalizesCodes() {
        assertEquals("DD62-3B1F", CheatStore.normalize("dd62-3b1f"))
        assertEquals("7E0DBE05", CheatStore.normalize(" 7e0dbe05 "))
        assertEquals("7E0DBE=05", CheatStore.normalize("7e0dbe=05"))
        assertEquals("7E0DBE=05", CheatStore.normalize("7E0DBE:05"))
        assertEquals("7E0DBE=05?01", CheatStore.normalize("7E0DBE=05?01"))
    }

    @Test
    fun joinsSeveralCodes() {
        assertEquals("DD62-3B1F+7E0DBE05", CheatStore.normalize("DD62-3B1F+7E0DBE05"))
        assertEquals("DD62-3B1F+7E0DBE05+C2A8-4F0D", CheatStore.normalize("DD62-3B1F 7E0DBE05\nC2A8-4F0D"))
        assertEquals("DD62-3B1F+7E0DBE05", CheatStore.normalize("DD62-3B1F, 7E0DBE05"))
    }

    @Test
    fun rejectsWhatTheCoreDoesNotRead() {
        assertNull(CheatStore.normalize(""))
        assertNull(CheatStore.normalize("   "))
        assertNull(CheatStore.normalize("DD623B1"))
        assertNull(CheatStore.normalize("GG62-3B1F"))
        assertNull(CheatStore.normalize("DD62-3B1F+nope"))
        assertNull(CheatStore.normalize("7E0DBE=5"))
    }
}

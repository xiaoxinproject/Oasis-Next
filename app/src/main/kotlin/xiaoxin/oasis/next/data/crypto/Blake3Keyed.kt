package xiaoxin.oasis.next.data.crypto

/**
 * 纯 Kotlin 实现的 keyed BLAKE3（对齐原 Dart 版 `blake3_keyed.dart` 与 3.1.10 协议）。
 */
object Blake3Keyed {
    private const val CHUNK_START = 1
    private const val CHUNK_END = 2
    private const val PARENT = 4
    private const val ROOT = 8
    private const val KEYED_HASH = 16

    private val IV = intArrayOf(
        0x6a09e667, 0xbb67ae85.toInt(), 0x3c6ef372, 0xa54ff53a.toInt(),
        0x510e527f, 0x9b05688c.toInt(), 0x1f83d9ab, 0x5be0cd19,
    )

    private val PERMUTATION = intArrayOf(
        2, 6, 3, 10, 7, 0, 4, 13, 1, 11, 12, 5, 9, 14, 15, 8,
    )

    fun keyedHash(key: ByteArray, input: ByteArray): ByteArray {
        require(key.size == 32) { "BLAKE3 keyed 模式要求 32 字节 key，实际 ${key.size}" }
        val keyWords = words(key, 0, key.size).copyOfRange(0, 8)
        val chunks = if (input.isEmpty()) 1 else (input.size + 1023) / 1024

        fun subtree(first: Int, count: Int): Output {
            if (count == 1) {
                val offset = first * 1024
                val remaining = input.size - offset
                val length = remaining.coerceAtMost(1024)
                val blocks = if (length <= 0) 1 else (length + 63) / 64
                var cv = keyWords
                for (index in 0 until blocks) {
                    val left = length - index * 64
                    val blockLength = left.coerceIn(0, 64)
                    val flags = KEYED_HASH or
                        (if (index == 0) CHUNK_START else 0) or
                        (if (index == blocks - 1) CHUNK_END else 0)
                    val out = Output(
                        cv = cv,
                        block = words(input, offset + index * 64, blockLength),
                        counter = first.toLong(),
                        blockLength = blockLength,
                        flags = flags,
                    )
                    if (index == blocks - 1) return out
                    cv = out.chaining()
                }
                error("BLAKE3 chunk 组装失败")
            }
            val leftCount = Integer.highestOneBit(count - 1)
            val leftCv = subtree(first, leftCount).chaining()
            val rightCv = subtree(first + leftCount, count - leftCount).chaining()
            val combined = IntArray(16)
            System.arraycopy(leftCv, 0, combined, 0, 8)
            System.arraycopy(rightCv, 0, combined, 8, 8)
            return Output(keyWords, combined, 0L, 64, KEYED_HASH or PARENT)
        }

        return subtree(0, chunks).root()
    }

    fun keyedHashHex(key: ByteArray, input: ByteArray): String {
        val digest = keyedHash(key, input)
        val sb = StringBuilder(digest.size * 2)
        for (b in digest) {
            val v = b.toInt() and 0xFF
            sb.append(HEX_CHARS[v ushr 4])
            sb.append(HEX_CHARS[v and 0x0F])
        }
        return sb.toString()
    }

    private const val HEX_CHARS = "0123456789abcdef"

    private fun words(bytes: ByteArray, offset: Int, length: Int): IntArray {
        val result = IntArray(16)
        val safeLength = length.coerceIn(0, 64)
        for (index in 0 until safeLength) {
            val pos = offset + index
            if (pos >= bytes.size) break
            result[index ushr 2] =
                result[index ushr 2] or ((bytes[pos].toInt() and 0xFF) shl (8 * (index and 3)))
        }
        return result
    }

    private fun compress(
        cv: IntArray,
        block: IntArray,
        counter: Long,
        length: Int,
        flags: Int,
    ): IntArray {
        val state = IntArray(16)
        System.arraycopy(cv, 0, state, 0, 8)
        System.arraycopy(IV, 0, state, 8, 4)
        state[12] = counter.toInt()
        state[13] = (counter ushr 32).toInt()
        state[14] = length
        state[15] = flags

        var message = block
        fun mix(a: Int, b: Int, c: Int, d: Int, x: Int, y: Int) {
            state[a] = state[a] + state[b] + x
            state[d] = Integer.rotateRight(state[d] xor state[a], 16)
            state[c] = state[c] + state[d]
            state[b] = Integer.rotateRight(state[b] xor state[c], 12)
            state[a] = state[a] + state[b] + y
            state[d] = Integer.rotateRight(state[d] xor state[a], 8)
            state[c] = state[c] + state[d]
            state[b] = Integer.rotateRight(state[b] xor state[c], 7)
        }

        repeat(7) {
            mix(0, 4, 8, 12, message[0], message[1])
            mix(1, 5, 9, 13, message[2], message[3])
            mix(2, 6, 10, 14, message[4], message[5])
            mix(3, 7, 11, 15, message[6], message[7])
            mix(0, 5, 10, 15, message[8], message[9])
            mix(1, 6, 11, 12, message[10], message[11])
            mix(2, 7, 8, 13, message[12], message[13])
            mix(3, 4, 9, 14, message[14], message[15])
            val next = IntArray(16)
            for (i in 0 until 16) {
                next[i] = message[PERMUTATION[i]]
            }
            message = next
        }

        val out = IntArray(16)
        for (i in 0 until 16) {
            out[i] = if (i < 8) state[i] xor state[i + 8] else state[i] xor cv[i - 8]
        }
        return out
    }

    private class Output(
        private val cv: IntArray,
        private val block: IntArray,
        private val counter: Long,
        private val blockLength: Int,
        private val flags: Int,
    ) {
        fun chaining(): IntArray = compress(cv, block, counter, blockLength, flags).copyOfRange(0, 8)

        fun root(): ByteArray {
            val words = compress(cv, block, 0L, blockLength, flags or ROOT)
            val result = ByteArray(32)
            for (i in 0 until 32) {
                result[i] = ((words[i ushr 2] ushr (8 * (i and 3))) and 0xFF).toByte()
            }
            return result
        }
    }
}

import Testing

@testable import Voiceloop

struct MessageStreamParserTests {
    static let stream = """
        event: message_start
        data: {"type":"message_start","message":{"id":"msg_1","type":"message"}}

        event: content_block_start
        data: {"type":"content_block_start","index":0,"content_block":{"type":"thinking","thinking":""}}

        event: content_block_delta
        data: {"type":"content_block_delta","index":0,"delta":{"type":"thinking_delta","thinking":"hmm"}}

        event: content_block_start
        data: {"type":"content_block_start","index":1,"content_block":{"type":"text","text":""}}

        event: content_block_delta
        data: {"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"Hello, "}}

        event: ping
        data: {"type": "ping"}

        event: content_block_delta
        data: {"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"world."}}

        event: message_delta
        data: {"type":"message_delta","delta":{"stop_reason":"end_turn"},"usage":{"output_tokens":4}}

        event: message_stop
        data: {"type":"message_stop"}
        """

    @Test func collectsOnlyTheText() {
        var parser = MessageStreamParser()
        for line in Self.stream.split(separator: "\n", omittingEmptySubsequences: false) {
            parser.consume(line: String(line))
        }
        #expect(parser.text == "Hello, world.")
        #expect(parser.stopReason == "end_turn")
        #expect(parser.isFinished)
        #expect(parser.errorType == nil)
    }

    @Test func reportsStreamErrors() {
        var parser = MessageStreamParser()
        parser.consume(line: #"data: {"type":"error","error":{"type":"overloaded_error","message":"Overloaded"}}"#)
        #expect(parser.errorType == "overloaded_error")
        #expect(parser.isFinished)
    }
}

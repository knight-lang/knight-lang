section 'PROMPT' do
	it 'should read a line from stdin, and not strip `\n`' do
		assert_result "foo\n", %|PROMPT|, stdin: "foo\n"
		assert_result "foo\n", %|PROMPT|, stdin: "foo\nbar"
		assert_result "foo\n", %|PROMPT|, stdin: "foo\nbar\nbaz"
	end

	it 'should not strip `\r\n`s either' do
		assert_result "foo\r\n", %|PROMPT|, stdin: "foo\r\n"
		assert_result "foo\r\n", %|PROMPT|, stdin: "foo\r\nbar"
		assert_result "bar\r\n", %|; PROMPT PROMPT|, stdin: "foo\nbar\r\n"
	end

	it 'should not add a `\n` if the final line doesnt have one' do
		assert_result "foo", %|PROMPT|, stdin: "foo"
		assert_result "bar", %|; PROMPT PROMPT|, stdin: "foo\nbar"
	end

	it 'should not consider `\r` as a newline' do
		assert_result "foo\rbar", %|PROMPT|, stdin: "foo\rbar"
		assert_result "foo\rbar\n", %|PROMPT|, stdin: "foo\rbar\nbaz"
	end

	it 'should not strip `\r` regardless of a `\r\n` sequences' do
		assert_result "foo",         %|PROMPT|, stdin: "foo"
		assert_result "foo\n",       %|PROMPT|, stdin: "foo\nbar"
		assert_result "foo\r\n",     %|PROMPT|, stdin: "foo\r\nbar"
		assert_result "foo\r\r\n",   %|PROMPT|, stdin: "foo\r\r\nbar"
		assert_result "foo\r\r\r\n", %|PROMPT|, stdin: "foo\r\r\r\nbar"
	end

	it 'should not consider `\r` in the middle of a line as a newline' do
		assert_result "foo\rbar",       %|PROMPT|, stdin: "foo\rbar"
		assert_result "foo\rbar\n",     %|PROMPT|, stdin: "foo\rbar\nbaz"
		assert_result "foo\rbar\r\n",   %|PROMPT|, stdin: "foo\rbar\r\nbaz"
		assert_result "foo\rbar\r\r\n", %|PROMPT|, stdin: "foo\rbar\r\r\nbaz"
	end

	it 'should not strip a final `\r` if it exists' do
		assert_result "foo\r",   %|PROMPT|, stdin: "foo\r"
		assert_result "foo\r\r", %|PROMPT|, stdin: "foo\r\r"
	end

	it 'should be able to read multiple lines' do
		assert_result "foo\n:bar\r\n:baz\n", %|++++ PROMPT ":" PROMPT ":" PROMPT|, stdin: "foo\nbar\r\nbaz\n"
	end

	it 'handles \r, \n, and \r\n by not removing them' do
		assert_result "", %|PROMPT|, stdin: ""
		assert_result "\r", %|PROMPT|, stdin: "\r"
		assert_result "\n", %|PROMPT|, stdin: "\n"
		assert_result "\r\n", %|PROMPT|, stdin: "\r\n"

		assert_result "x", %|PROMPT|, stdin: "x"
		assert_result "x\r", %|PROMPT|, stdin: "x\r"
		assert_result "x\n", %|PROMPT|, stdin: "x\n"
		assert_result "x\r\n", %|PROMPT|, stdin: "x\r\n"

		assert_result "\n\r\n", %|+ PROMPT PROMPT|, stdin: "\n\r\nx"
	end

	it 'should return an empty string at EOF' do
		assert_result "", %|PROMPT|, stdin: ""
		assert_result "", %|+ PROMPT PROMPT|, stdin: ""
		assert_result "", %|; PROMPT PROMPT|, stdin: "foobar\r\n"
		assert_result "", %|; PROMPT PROMPT|, stdin: "foobar\n"
	end
end

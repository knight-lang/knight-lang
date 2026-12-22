section 'OUTPUT' do
	before do
		def assert_stdout(expected, expr)
			assert_equal expected, tester.execute(expr)
		end
	end

	it 'prints nothing with no string' do
		assert_stdout "", %|OUTPUT ""|
	end

	it 'should return its argument' do
		assert_stdout %|hello"hello"|, %|DUMP OUTPUT "hello"|
		assert_stdout %|truetrue|, %|DUMP OUTPUT TRUE|
		assert_stdout %|123123|, %|DUMP OUTPUT 123|
		assert_stdout %|a\r\n"a\\r\\n"|, %|DUMP OUTPUT "a\r\n"|
	end

	it 'prints normally' do
		assert_stdout "1", %|OUTPUT "1"|
		assert_stdout "hello world", %|OUTPUT "hello world"|
	end

	it 'does not treat trailing newlines specially' do
		assert_stdout "foobar\nbaz", %|OUTPUT "foobar\nbaz"|
		assert_stdout "foobar\nbaz\n", %|OUTPUT "foobar\nbaz\n"|
		assert_stdout "foobar\nbaz\n\n", %|OUTPUT "foobar\nbaz\n\n"|
	end

	# It did in earlier knights; makes sure they're up-to-spec.
	it 'wont treat a trailing `\` specially' do
		assert_stdout "\\", %|OUTPUT "\\"|
		assert_stdout "hello\\", %|OUTPUT "hello\\"|
		assert_stdout "world\n\\", %|OUTPUT "world\n\\"|
	end

	it 'converts values to a string' do
		assert_stdout "123", %|OUTPUT 123|
		assert_stdout "-123", %|OUTPUT ~123|
		assert_stdout "true", %|OUTPUT TRUE|
		assert_stdout "false", %|OUTPUT FALSE|
		assert_stdout "", %|OUTPUT NULL|
		assert_stdout "", %|OUTPUT @|
		assert_stdout "1\n2\n3", %|OUTPUT +@123|
	end

	it 'does not allow blocks or variables as the first operand', when_testing: :strict_types do
		refute_runs %|; = a "3" : OUTPUT BLOCK a|
		refute_runs %|OUTPUT BLOCK QUIT 0|
	end

	it 'requires exactly one argument', when_testing: :argument_count do
		refute_runs %|OUTPUT|
		assert_runs { tester.execute %|OUTPUT "1"| }
	end
end

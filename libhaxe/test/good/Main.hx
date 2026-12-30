class Main
{
	static function main()
	{
		var list = [for (i in 0...10) i * 2];
		trace(list.join(", "));
	}
}

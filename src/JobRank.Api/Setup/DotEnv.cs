namespace JobRank.Api.Setup;

public static class DotEnv
{
    /// <summary>
    /// Çalışma klasöründen yukarı doğru ilk .env dosyasını bulup ortam değişkenlerine ekler.
    /// Önceden tanımlı değişkenler ezilmez; dosya yoksa hiçbir şey yapmaz.
    /// </summary>
    public static void Load()
    {
        for (var dir = new DirectoryInfo(Directory.GetCurrentDirectory()); dir is not null; dir = dir.Parent)
        {
            var path = Path.Combine(dir.FullName, ".env");
            if (!File.Exists(path))
            {
                continue;
            }

            foreach (var (key, value) in Parse(File.ReadLines(path)))
            {
                if (Environment.GetEnvironmentVariable(key) is null)
                {
                    Environment.SetEnvironmentVariable(key, value);
                }
            }

            return;
        }
    }

    public static IEnumerable<(string Key, string Value)> Parse(IEnumerable<string> lines)
    {
        foreach (var line in lines.Select(l => l.Trim()))
        {
            var separator = line.IndexOf('=');
            if (line.StartsWith('#') || separator <= 0)
            {
                continue;
            }

            var value = line[(separator + 1)..].Trim();
            if (value.Length >= 2 && (value[0] is '"' or '\'') && value[^1] == value[0])
            {
                value = value[1..^1];
            }

            yield return (line[..separator].Trim(), value);
        }
    }
}

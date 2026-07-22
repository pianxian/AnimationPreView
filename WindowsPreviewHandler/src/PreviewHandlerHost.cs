using System;
using System.IO;

namespace Bandian.PreviewHandler;

internal static class PreviewHandlerHost
{
    public static string DetectFormat(string filePath)
    {
        var extension = Path.GetExtension(filePath)?.ToLowerInvariant();
        return extension switch
        {
            ".svga" => "svga",
            ".pag" => "pag",
            ".mp4" => "vap",
            _ => "unsupported"
        };
    }
}

using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;

namespace VideoMerger.App
{
    /// <summary>
    /// Muat DLL pendamping dari dalam exe-nya sendiri.
    ///
    /// Tanpa ini distribusinya jadi dua berkas, dan menyalin "VideoMerger.exe"
    /// saja ke flashdisk menghasilkan aplikasi yang gagal jalan dengan pesan
    /// yang tidak menjelaskan apa-apa. Versi sebelumnya berupa satu berkas
    /// tunggal, dan sifat itu layak dipertahankan.
    ///
    /// Pencariannya dipasang sebelum tipe apa pun dari Core disentuh - itulah
    /// sebabnya ia berada di kelas terpisah dan dipanggil dari baris pertama
    /// Main: CLR memuat assembly saat metode yang MEMAKAINYA di-JIT, bukan
    /// saat barisnya dijalankan, jadi memasangnya di tengah metode yang juga
    /// menyebut tipe Core sudah terlambat.
    /// </summary>
    internal static class EmbeddedAssemblies
    {
        public static void Install()
        {
            AppDomain.CurrentDomain.AssemblyResolve += (sender, args) =>
            {
                string wanted = new AssemblyName(args.Name).Name + ".dll";
                var host = Assembly.GetExecutingAssembly();

                // Namanya dicocokkan lewat akhiran, bukan disusun dari nama
                // assembly: nama assembly di sini "VideoMerger" sedangkan
                // resource-nya berawalan namespace "VideoMerger.App", jadi
                // menyusunnya menghasilkan nama yang tidak pernah cocok - dan
                // gagalnya baru terlihat saat exe dijalankan sendirian.
                string resource = null;
                bool gzip = false;
                foreach (string name in host.GetManifestResourceNames())
                {
                    if (name.EndsWith(wanted + ".gz", StringComparison.OrdinalIgnoreCase))
                    { resource = name; gzip = true; break; }
                    if (name.EndsWith(wanted, StringComparison.OrdinalIgnoreCase))
                    { resource = name; break; }
                }
                if (resource == null) return null;

                using (Stream raw = host.GetManifestResourceStream(resource))
                {
                    if (raw == null) return null;
                    // DLL-nya ditanam terkompresi (lihat target EmbedDependencies
                    // di csproj); tanpa itu exe membengkak tiga kali lipat.
                    using (Stream stream = gzip
                               ? (Stream)new GZipStream(raw, CompressionMode.Decompress)
                               : raw)
                    using (var buffer = new MemoryStream())
                    {
                        stream.CopyTo(buffer);
                        return Assembly.Load(buffer.ToArray());
                    }
                }
            };
        }
    }
}

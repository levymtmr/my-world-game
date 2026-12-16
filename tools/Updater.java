package com.levymtmr.valeambar;

import android.app.Activity;
import android.content.*;
import android.content.pm.*;
import android.net.Uri;
import android.os.Build;
import java.io.File;
import java.util.Arrays;

@SuppressWarnings("deprecation")
public final class Updater {
    public static int version(Activity a) throws PackageManager.NameNotFoundException {
        return a.getPackageManager().getPackageInfo(a.getPackageName(), 0).versionCode;
    }

    public static String install(Activity a, String path, int expected) {
        try {
            String id = a.getPackageName();
            PackageManager pm = a.getPackageManager();
            PackageInfo current = pm.getPackageInfo(id, PackageManager.GET_SIGNATURES);
            PackageInfo next = pm.getPackageArchiveInfo(path, PackageManager.GET_SIGNATURES);
            if (next == null || !id.equals(next.packageName) || next.versionCode != expected
                    || expected <= current.versionCode || current.signatures == null
                    || !Arrays.equals(current.signatures, next.signatures))
                return "Pacote ou assinatura inválida";
            if (Build.VERSION.SDK_INT >= 26 && !pm.canRequestPackageInstalls()) {
                a.startActivity(new Intent(android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:" + id)));
                return "Após autorizar no Android, toque em Atualizar";
            }
            Uri uri = (Uri) Class.forName("androidx.core.content.FileProvider")
                .getMethod("getUriForFile", Context.class, String.class, File.class)
                .invoke(null, a, id + ".fileprovider", new File(path));
            a.startActivity(new Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION));
            return "Confirme a atualização no Android";
        } catch (Exception e) {
            return "O Android não conseguiu abrir o instalador";
        }
    }
}

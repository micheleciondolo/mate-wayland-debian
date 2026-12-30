/* "Spazio": an empty item for mate-panel, as wide as the user wants. Since
 * 1.29.3 the panel puts its items one right after the other; this makes room
 * between them. Loaded by the panel itself (applets in a process of their own
 * do not work on Wayland). The width is a setting of each item, changed in
 * "Pannello" and followed at once. */
#include <mate-panel-applet.h>
#include <mate-panel-applet-gsettings.h>

static void
update (MatePanelApplet *applet)
{
        GSettings *settings = g_object_get_data (G_OBJECT (applet), "settings");
        MatePanelAppletOrient orient = mate_panel_applet_get_orient (applet);
        gboolean level = orient == MATE_PANEL_APPLET_ORIENT_UP ||
                         orient == MATE_PANEL_APPLET_ORIENT_DOWN;
        int width = g_settings_get_int (settings, "width");

        gtk_widget_set_size_request (GTK_WIDGET (applet), level ? width : -1, level ? -1 : width);
}

static gboolean
fill (MatePanelApplet *applet, const char *iid, gpointer data)
{
        GSettings *settings;

        if (g_strcmp0 (iid, "MikilinuxSpace") != 0)
                return FALSE;
        settings = mate_panel_applet_settings_new (applet, "org.mikilinux.panel.space");
        if (settings == NULL)
                return FALSE;
        g_object_set_data_full (G_OBJECT (applet), "settings", settings, g_object_unref);
        mate_panel_applet_set_flags (applet, MATE_PANEL_APPLET_EXPAND_MINOR);
        g_signal_connect_object (settings, "changed::width", G_CALLBACK (update), applet, G_CONNECT_SWAPPED);
        g_signal_connect (applet, "change-orient", G_CALLBACK (update), NULL);
        update (applet);
        gtk_widget_show_all (GTK_WIDGET (applet));
        return TRUE;
}

MATE_PANEL_APPLET_IN_PROCESS_FACTORY ("MikilinuxSpaceFactory", PANEL_TYPE_APPLET, "Space", fill, NULL)

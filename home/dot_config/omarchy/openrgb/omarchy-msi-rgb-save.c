#include <ctype.h>
#include <hidapi/hidapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MSI_VID 0x1462
#define MSI_MAG_B650_TOMAHAWK_WIFI_PID 0x7D75
#define MSI_MYSTIC_LIGHT_REPORT_ID 0x52
#define MSI_MYSTIC_LIGHT_REPORT_SIZE 185
#define MSI_MYSTIC_LIGHT_SAVE_OFFSET 184

#define MSI_JRGB1_OFFSET 1
#define MSI_JRAINBOW1_OFFSET 31
#define MSI_JRAINBOW2_OFFSET 42
#define MSI_JRGB2_OFFSET 174

#define MSI_ZONE_STATIC 1
#define MSI_ZONE_BRIGHTNESS_MAX 10
#define MSI_ZONE_COLOR_FLAG_USE_CUSTOM_COLOR 0x80
#define MSI_JRAINBOW1_MAX_LEDS 200
#define MSI_JRAINBOW2_MAX_LEDS 240

static void set_zone_static(
    unsigned char *report,
    int offset,
    int led_count,
    unsigned char red,
    unsigned char green,
    unsigned char blue)
{
    unsigned char *zone = report + offset;

    zone[0] = MSI_ZONE_STATIC;
    zone[1] = red;
    zone[2] = green;
    zone[3] = blue;
    zone[4] = (unsigned char)(MSI_ZONE_BRIGHTNESS_MAX << 2);
    zone[5] = red;
    zone[6] = green;
    zone[7] = blue;
    zone[8] |= MSI_ZONE_COLOR_FLAG_USE_CUSTOM_COLOR;
    zone[9] = 0;

    if(led_count >= 0)
    {
        zone[10] = (unsigned char)led_count;
    }
}

static int parse_color(const char *argument, unsigned char *red,
    unsigned char *green, unsigned char *blue)
{
    const char *hex = argument;
    unsigned long value;

    if(hex[0] == '#')
    {
        hex++;
    }

    if(strlen(hex) != 6)
    {
        return 0;
    }

    for(int i = 0; i < 6; i++)
    {
        if(!isxdigit((unsigned char)hex[i]))
        {
            return 0;
        }
    }

    value = strtoul(hex, NULL, 16);
    *red = (unsigned char)((value >> 16) & 0xFF);
    *green = (unsigned char)((value >> 8) & 0xFF);
    *blue = (unsigned char)(value & 0xFF);
    return 1;
}

int main(int argc, char **argv)
{
    struct hid_device_info *devices = NULL;
    struct hid_device_info *entry;
    hid_device *device = NULL;
    unsigned char report[MSI_MYSTIC_LIGHT_REPORT_SIZE] = {
        MSI_MYSTIC_LIGHT_REPORT_ID
    };
    int apply_color = 0;
    int save = 1;
    int arg_index = 1;
    unsigned char red = 0;
    unsigned char green = 0;
    unsigned char blue = 0;
    int result = 1;

    if(argc > 1 && strcmp(argv[1], "--no-save") == 0)
    {
        save = 0;
        arg_index++;
    }

    if(argc > arg_index)
    {
        if(argc != arg_index + 1
            || !parse_color(argv[arg_index], &red, &green, &blue))
        {
            fputs("Usage: omarchy-msi-rgb-save [--no-save] [RRGGBB]\n", stderr);
            return 1;
        }
        apply_color = 1;
    }

    if(hid_init() != 0)
    {
        fputs("Unable to initialize HIDAPI\n", stderr);
        return 1;
    }

    devices = hid_enumerate(MSI_VID, MSI_MAG_B650_TOMAHAWK_WIFI_PID);

    for(entry = devices; entry != NULL; entry = entry->next)
    {
        device = hid_open_path(entry->path);

        if(device == NULL)
        {
            continue;
        }

        report[0] = MSI_MYSTIC_LIGHT_REPORT_ID;

        if(hid_get_feature_report(device, report, sizeof(report))
            == (int)sizeof(report)
            && report[0] == MSI_MYSTIC_LIGHT_REPORT_ID)
        {
            break;
        }

        hid_close(device);
        device = NULL;
    }

    if(device == NULL)
    {
        fputs("MSI MAG B650 TOMAHAWK WIFI RGB controller was not found\n",
              stderr);
        goto cleanup;
    }

    if(apply_color)
    {
        /*
         * Set every header to Static with the requested color. The resizable
         * JRAINBOW headers need their LED count too; OpenRGB leaves them at 0
         * until configured, which makes the board skip them.
         */
        set_zone_static(report, MSI_JRGB1_OFFSET, -1, red, green, blue);
        set_zone_static(report, MSI_JRAINBOW1_OFFSET,
            MSI_JRAINBOW1_MAX_LEDS, red, green, blue);
        set_zone_static(report, MSI_JRAINBOW2_OFFSET,
            MSI_JRAINBOW2_MAX_LEDS, red, green, blue);
        set_zone_static(report, MSI_JRGB2_OFFSET, -1, red, green, blue);
    }

    /*
     * The OpenRGB MSI 185-byte driver uses the final byte as its manual-save
     * flag. Send the controller's state with that flag enabled so the active
     * Static color survives controller resets and power cycles.
     */
    report[MSI_MYSTIC_LIGHT_SAVE_OFFSET] = save ? 1 : 0;

    if(hid_send_feature_report(device, report, sizeof(report))
        != (int)sizeof(report))
    {
        fputs("Failed to save the MSI Mystic Light state\n", stderr);
        goto cleanup;
    }

    result = 0;

cleanup:
    if(device != NULL)
    {
        hid_close(device);
    }

    hid_free_enumeration(devices);
    hid_exit();
    return result;
}

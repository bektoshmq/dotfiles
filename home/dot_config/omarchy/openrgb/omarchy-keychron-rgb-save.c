#include <hidapi/hidapi.h>
#include <stdio.h>
#include <string.h>

#define KEYCHRON_VID 0x3434
#define KEYCHRON_QMK_USAGE_PAGE 0xFF60
#define KEYCHRON_QMK_USAGE 0x61
#define KEYCHRON_REPORT_SIZE 32
#define KEYCHRON_RGB_CMD 0xA8
#define KEYCHRON_RGB_SAVE 0x02

int main(void)
{
    struct hid_device_info *devices = NULL;
    struct hid_device_info *entry;
    hid_device *device = NULL;
    unsigned char report[KEYCHRON_REPORT_SIZE + 1] = { 0 };
    int result = 1;

    if(hid_init() != 0)
    {
        fputs("Unable to initialize HIDAPI\n", stderr);
        return 1;
    }

    devices = hid_enumerate(KEYCHRON_VID, 0);

    for(entry = devices; entry != NULL; entry = entry->next)
    {
        if(entry->usage_page != KEYCHRON_QMK_USAGE_PAGE
            || entry->usage != KEYCHRON_QMK_USAGE)
        {
            continue;
        }

        device = hid_open_path(entry->path);

        if(device == NULL)
        {
            continue;
        }

        /*
         * The QMK Keychron RGB extension uses VIA raw HID reports. The
         * controller is expected to answer the save command with the same
         * command and sub-command bytes.
         */
        memset(report, 0, sizeof(report));
        report[0] = 0;
        report[1] = KEYCHRON_RGB_CMD;
        report[2] = KEYCHRON_RGB_SAVE;

        if(hid_write(device, report, sizeof(report)) == (int)sizeof(report))
        {
            int bytes_read = hid_read_timeout(
                device, report, KEYCHRON_REPORT_SIZE, 1000);

            if(bytes_read >= 2
                && report[0] == KEYCHRON_RGB_CMD
                && report[1] == KEYCHRON_RGB_SAVE)
            {
                result = 0;
            }
        }

        hid_close(device);
        device = NULL;

        if(result == 0)
        {
            break;
        }
    }

    if(result != 0)
    {
        fputs("Keychron K2 HE RGB controller was not found or did not save\n",
              stderr);
    }

    if(devices != NULL)
    {
        hid_free_enumeration(devices);
    }

    hid_exit();
    return result;
}

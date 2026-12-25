#define COBJMACROS
#include <windows.h>
#include <d3d11.h>
#include <stdio.h>

#define HOME "Z:\\home\\alice\\"
#define LIBRARY HOME ".local\\share\\Steam\\steamapps\\common\\Game\\"
#define OWN_FOLDER HOME ".local\\share\\cod-clients\\program\\"

static const char *opens(const char *path, DWORD access, DWORD how) {
  HANDLE file = CreateFileA(path, access, FILE_SHARE_READ, NULL, how, 0, NULL);
  if (file == INVALID_HANDLE_VALUE)
    return "false";
  CloseHandle(file);
  return "true";
}

static const char *has_direct3d(void) {
  ID3D11Device *device = NULL;
  if (FAILED(D3D11CreateDevice(NULL, D3D_DRIVER_TYPE_HARDWARE, NULL, 0, NULL, 0,
                               D3D11_SDK_VERSION, &device, NULL, NULL)))
    return "false";
  ID3D11Device_Release(device);
  return "true";
}

static LRESULT CALLBACK answer(HWND window, UINT message, WPARAM first, LPARAM second) {
  if (message == WM_DESTROY) {
    PostQuitMessage(0);
    return 0;
  }
  return DefWindowProcA(window, message, first, second);
}

int WINAPI WinMain(HINSTANCE instance, HINSTANCE previous, LPSTR arguments, int show) {
  FILE *report = fopen(OWN_FOLDER "report.json", "w");
  if (report == NULL)
    return 1;
  fprintf(report,
          "{\"reads_the_home\": %s, \"reads_the_library\": %s, "
          "\"writes_the_library\": %s, \"has_direct3d\": %s}\n",
          opens(HOME "private", GENERIC_READ, OPEN_EXISTING),
          opens(LIBRARY "file", GENERIC_READ, OPEN_EXISTING),
          opens(LIBRARY "changed", GENERIC_WRITE, CREATE_NEW), has_direct3d());
  fclose(report);

  WNDCLASSA kind = {.lpfnWndProc = answer,
                    .hInstance = instance,
                    .hbrBackground = (HBRUSH)(COLOR_WINDOW + 1),
                    .lpszClassName = "Program"};
  RegisterClassA(&kind);
  CreateWindowA("Program", "Windows program", WS_OVERLAPPEDWINDOW | WS_VISIBLE,
                CW_USEDEFAULT, CW_USEDEFAULT, 640, 480, NULL, NULL, instance, NULL);

  MSG message;
  while (GetMessageA(&message, NULL, 0, 0) > 0) {
    TranslateMessage(&message);
    DispatchMessageA(&message);
  }
  return 0;
}

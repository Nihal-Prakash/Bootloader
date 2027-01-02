#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <unistd.h>

static void setup(void) {
  // access kernel managed devices
  mount("devtmpfs", "/dev", "/devtmpfs", 0, NULL);

  int fd = open("/dev/console", O_RDWR);

  if (fd < 0)
    for (;;)
      pause();

  for (int i = 0; i < 3; i++) {
    if (dup2(fd, i) < 0)
      for (;;)
        pause();
  }

  if (fd > 2)
    close(fd);
  if (mount("proc", "/proc", "proc", 0, NULL))
    perror("/proc");
  if (mount("sysfs", "/sys", "sysfs", 0, NULL))
    perror("/sys");
}

static void list_dir(const char *path) {
  DIR *dir = opendir(path);

  // fuck error checks

  for (;;) {
    errno = 0;
    struct dirent *e = readdir(dir);

    if (!e)
      break;

    if (e->d_name[0] != '.')
      puts(e->d_name);
  }

  closedir(dir);
}

static void cat_file(const char *path) {
  FILE *f = fopen(path, "r");

  int c;

  while ((c = fgetc(f)) != EOF)
    if (putchar(c) == EOF) {
      perror("stdout");
      break;
    }

  fclose(f);
}

static void run(char *line) {
  const char *sep = " \t\r\n";

  char *cmd = strtok(line, sep);
  if (!cmd)
    return;

  char *arg = strtok(NULL, sep);

  if (strtok(NULL, sep)) {
    puts("Too many arguments");
    return;
  }

  if (!strcmp(cmd, "pwd")) {
    if (arg) {
      puts("Usage: pwd");
      return;
    }

    char *cwd = getcwd(NULL, 0);

    if (cwd) {
      puts(cwd);
      free(cwd);
    } else
      perror("pwd");

  } else if (!strcmp(cmd, "ls")) {
    list_dir(arg ? arg : ".");

  } else if (!strcmp(cmd, "cd")) {
    if (!arg)
      puts("Usage: cd DIR");
    else if (chdir(arg))
      perror(arg);

  } else if (!strcmp(cmd, "mkdir")) {
    if (!arg)
      puts("Usage: mkdir DIR");
    else if (mkdir(arg, 0755))
      perror(arg);

  } else if (!strcmp(cmd, "cat")) {
    if (arg)
      cat_file(arg);
    else
      puts("Usage: cat FILE");

  } else
    printf("Unknown command: %s\n", cmd);
}

int main(int argc, char *argv[]) {
  int init = getpid() == 1;
  if (init)
    setup();

  char *line = NULL;
  size_t cap = 0;

  for (;;) {
    printf("$ ");
    fflush(stdout);

    if (getline(&line, &cap, stdin) < 0) {
      if (!init)
        return 0;
      clearerr(stdin);
      sleep(1);
      continue;
    }

    run(line);
  }
  return 0;
}

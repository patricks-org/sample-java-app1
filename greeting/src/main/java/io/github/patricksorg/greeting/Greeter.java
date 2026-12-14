// Demo: a greeting-only change; its dependents (app) must be retested too.
package io.github.patricksorg.greeting;

/** Formats the service's greeting. Plain Java, so it is testable without Spring. */
public final class Greeter {

  /** The name used when the caller gives none. */
  public static final String DEFAULT_NAME = "world";

  /** Returns {@code "Hello, <name>!"}, falling back to {@value #DEFAULT_NAME} when blank. */
  public String greet(String name) {
    String who = (name == null || name.isBlank()) ? DEFAULT_NAME : name.strip();
    return "Hello, " + who + "!";
  }
}

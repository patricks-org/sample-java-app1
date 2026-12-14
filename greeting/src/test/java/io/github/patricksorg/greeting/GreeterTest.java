package io.github.patricksorg.greeting;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class GreeterTest {

  private final Greeter greeter = new Greeter();

  @Test
  void greetsByName() {
    assertEquals("Hello, Patrick!", greeter.greet("Patrick"));
  }

  @Test
  void stripsSurroundingWhitespace() {
    assertEquals("Hello, Patrick!", greeter.greet("  Patrick "));
  }

  @Test
  void fallsBackToWorldWhenBlankOrMissing() {
    assertEquals("Hello, world!", greeter.greet(null));
    assertEquals("Hello, world!", greeter.greet(" "));
  }
}

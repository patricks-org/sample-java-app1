package io.github.patricksorg.sampleapp1;

import io.github.patricksorg.greeting.Greeter;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
class GreetingController {

  record Greeting(String message) {}

  private final Greeter greeter = new Greeter();

  // GET /greeting?name=... (defaults to "world"), text from the greeting module.
  @GetMapping("/greeting")
  Greeting greeting(@RequestParam(defaultValue = Greeter.DEFAULT_NAME) String name) {
    return new Greeting(greeter.greet(name));
  }
}

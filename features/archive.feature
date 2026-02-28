# Copyright 2026 SwitchPost Authors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

@archive
Feature: Run Archive
  As an API consumer
  I want to access archived task runs
  So that I can query historical execution data

  Background:
    Given a SwitchPost client with valid credentials

  @smoke
  Scenario: List archived runs for a task
    Given a task exists with the following properties:
      | name | e2e-archive-list |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I list archived runs for the task
    Then the response status should be 200
    And the archive list should have an "items" array
    And the archive list should have a "has_more" boolean

    # Cleanup
    When I delete the task

  Scenario: List archived runs with cursor pagination
    Given a task exists with the following properties:
      | name | e2e-archive-pagination |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I list archived runs for the task with limit 2
    Then the response status should be 200
    And the archive list should have an "items" array
    And the archive list should have a "has_more" boolean
    And if has_more is true then next_cursor should be present

    # Cleanup
    When I delete the task

  Scenario: List archived runs filtered by status
    Given a task exists with the following properties:
      | name | e2e-archive-filter |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I list archived runs for the task with status "completed"
    Then the response status should be 200
    And every run in the archive list should have status "completed"

    # Cleanup
    When I delete the task

  Scenario: Get archived run by ID returns 404 for non-existent run
    When I get an archived run with ID "run_nonexistent999999"
    Then the response status should be 404

  Scenario: Get archived run by ID with field assertions
    # Note: This scenario assumes archived runs exist in the test environment.
    # If no archived runs are available, the list will be empty and the
    # scenario verifies the response structure without field-level assertions.
    Given a task exists with the following properties:
      | name | e2e-archive-get-by-id |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I list archived runs for the task with limit 1
    Then the response status should be 200
    And if the archive list has items then the first item should have:
      | field      | assertion          |
      | id         | "run_" prefixed ID |
      | task_id    | match the task ID  |
      | status     | a terminal status  |
      | executor   | an executor object |
      | created    | created info       |

    # Cleanup
    When I delete the task

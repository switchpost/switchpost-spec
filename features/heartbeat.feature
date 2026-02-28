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

@heartbeat
Feature: Heartbeat Monitoring
  As an API consumer
  I want to monitor external services using heartbeat triggers
  So that I can detect failures and take corrective action

  Background:
    Given a SwitchPost client with valid credentials
    And a task exists with the following properties:
      | name | e2e-heartbeat-parent |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

  @smoke
  Scenario: Authenticated check-in and heartbeat state
    Given a heartbeat trigger exists on the task with the following properties:
      | name                  | e2e-heartbeat-checkin |
      | type                  | heartbeat             |
      | heartbeat_interval_ms | 60000                 |
      | failure_threshold     | 3                     |
      | recovery_threshold    | 1                     |

    # Perform an authenticated check-in
    When I check in on the trigger with:
      | status | ok |
    Then the response status should be 200
    And the response ok should be true

    # Read heartbeat state
    When I get the heartbeat state for the trigger
    Then the response status should be 200
    And the heartbeat state trigger_id should match the trigger ID
    And the heartbeat state current_status should be "ok"
    And the heartbeat state last_checkin_at should be present
    And the heartbeat state last_checkin_status should be "ok"
    And the heartbeat state consecutive_successes should be at least 1
    And the heartbeat state should have a version integer
    And the heartbeat state should have an updated_at timestamp
    And the heartbeat state next_expected_by should be a timestamp

    # Cleanup
    When I delete the trigger

  Scenario: Check-in with in_progress status
    Given a heartbeat trigger exists on the task with the following properties:
      | name                  | e2e-heartbeat-in-progress |
      | type                  | heartbeat                 |
      | heartbeat_interval_ms | 60000                     |
      | failure_threshold     | 3                         |
      | recovery_threshold    | 1                         |

    When I check in on the trigger with:
      | status  | in_progress           |
      | payload | {"step": "importing"} |
    Then the response status should be 200
    And the response ok should be true

    When I get the heartbeat state for the trigger
    Then the response status should be 200
    And the heartbeat state last_checkin_status should be "in_progress"
    And the heartbeat state in_progress_since should be present
    And the heartbeat state last_checkin_payload should contain "step"

    # Cleanup
    When I delete the trigger

  Scenario: Check-in with error status
    Given a heartbeat trigger exists on the task with the following properties:
      | name                  | e2e-heartbeat-error |
      | type                  | heartbeat           |
      | heartbeat_interval_ms | 60000               |
      | failure_threshold     | 3                   |
      | recovery_threshold    | 1                   |

    When I check in on the trigger with:
      | status  | error                        |
      | payload | {"error": "connection lost"} |
    Then the response status should be 200
    And the response ok should be true

    When I get the heartbeat state for the trigger
    Then the response status should be 200
    And the heartbeat state last_checkin_status should be "error"
    And the heartbeat state consecutive_failures should be at least 1

    # Cleanup
    When I delete the trigger

  Scenario: Token-based check-in (unauthenticated)
    Given a heartbeat trigger exists on the task with the following properties:
      | name                  | e2e-heartbeat-token |
      | type                  | heartbeat           |
      | heartbeat_interval_ms | 60000               |
      | failure_threshold     | 3                   |
      | recovery_threshold    | 1                   |
    And the trigger has check-in tokens

    # Use the token endpoint (no authentication required)
    When I check in using the token with:
      | status | ok |
    Then the response status should be 200
    And the response ok should be true

    When I get the heartbeat state for the trigger
    Then the response status should be 200
    And the heartbeat state last_checkin_status should be "ok"

    # Cleanup
    When I delete the trigger

  Scenario: Token-based check-in with in_progress and error statuses
    Given a heartbeat trigger exists on the task with the following properties:
      | name                  | e2e-heartbeat-token-statuses |
      | type                  | heartbeat                    |
      | heartbeat_interval_ms | 60000                        |
      | failure_threshold     | 3                            |
      | recovery_threshold    | 1                            |
    And the trigger has check-in tokens

    When I check in using the token with:
      | status  | in_progress      |
      | payload | {"job": "start"} |
    Then the response status should be 200

    When I check in using the token with:
      | status | error |
    Then the response status should be 200

    When I get the heartbeat state for the trigger
    Then the response status should be 200
    And the heartbeat state last_checkin_status should be "error"

    # Cleanup
    When I delete the trigger

  Scenario: Rotate check-in token
    Given a heartbeat trigger exists on the task with the following properties:
      | name                  | e2e-heartbeat-rotate |
      | type                  | heartbeat            |
      | heartbeat_interval_ms | 60000                |
      | failure_threshold     | 3                    |
      | recovery_threshold    | 1                    |
    And the trigger has check-in tokens
    And I save the first check-in token

    # Rotate token: get a new one
    When I rotate the check-in token for the trigger
    Then the response status should be 200
    And the response should include a "token" string
    And the new token should have a "chk_" prefix

    # Verify the new token works
    When I check in using the new token with:
      | status | ok |
    Then the response status should be 200

    # Rotate again and revoke the previous new token
    When I rotate the check-in token for the trigger revoking the previous token
    Then the response status should be 200
    And the response should include a "token" string

    # Verify the revoked token no longer works
    When I check in using the revoked token with:
      | status | ok |
    Then the response status should be 401

    # Cleanup
    When I delete the trigger

  Scenario: Heartbeat state for new trigger has default values
    Given a heartbeat trigger exists on the task with the following properties:
      | name                  | e2e-heartbeat-defaults |
      | type                  | heartbeat              |
      | heartbeat_interval_ms | 60000                  |
      | failure_threshold     | 3                      |
      | recovery_threshold    | 1                      |

    When I get the heartbeat state for the trigger
    Then the response status should be 200
    And the heartbeat state consecutive_failures should be 0
    And the heartbeat state consecutive_successes should be 0
    And the heartbeat state is_alerting should be false

    # Cleanup
    When I delete the trigger

  @cleanup
  Scenario: Cleanup parent task
    When I delete the parent task
    Then the response status should be 204

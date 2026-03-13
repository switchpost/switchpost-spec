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

@connections
Feature: Connection Management
  As an API consumer
  I want to manage connections to external backend systems
  So that I can reuse endpoint configuration across tasks

  Background:
    Given a SwitchPost client with valid credentials

  @smoke
  Scenario: CRUD lifecycle for an SQS connection
    # Create
    When I create a connection with the following properties:
      | name   | e2e-sqs-conn                                                                                      |
      | type   | sqs                                                                                               |
      | config | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/test-queue", "region": "us-east-1"} |
    Then the response status should be 201
    And the connection should have a "conn_" prefixed ID
    And the connection name should be "e2e-sqs-conn"
    And the connection type should be "sqs"

    # Get by ID
    When I get the connection by its ID
    Then the response status should be 200
    And the connection name should be "e2e-sqs-conn"
    And the connection type should be "sqs"

    # List
    When I list connections
    Then the response status should be 200
    And the connection list should have an "items" array
    And the connection list should contain at least 1 connection
    And the connection list should contain the created connection

    # Update name
    When I update the connection with the following properties:
      | name | e2e-sqs-conn-updated |
    Then the response status should be 200
    And the connection name should be "e2e-sqs-conn-updated"

    # Verify update persisted
    When I get the connection by its ID
    Then the response status should be 200
    And the connection name should be "e2e-sqs-conn-updated"

    # Delete
    When I delete the connection
    Then the response status should be 204

  Scenario: Referential integrity prevents deleting a connection referenced by a task
    # Create connection
    When I create a connection with the following properties:
      | name   | e2e-ref-conn                                                                                      |
      | type   | sqs                                                                                               |
      | config | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/test-queue", "region": "us-east-1"} |
    Then the response status should be 201
    And the connection should have a "conn_" prefixed ID

    # Create a task that references the connection
    When I create a task referencing the connection with name "conn-test-task"
    Then the response status should be 201

    # Try to delete the connection — must fail with 409
    When I delete the connection
    Then the response status should be 409

    # Delete the referencing task first
    When I delete the task
    Then the response status should be 204

    # Now the connection can be deleted
    When I delete the connection
    Then the response status should be 204

  Scenario: Creating a connection with a duplicate name returns 409
    When I create a connection with the following properties:
      | name   | e2e-dup-conn                                                                                      |
      | type   | sqs                                                                                               |
      | config | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/test-queue", "region": "us-east-1"} |
    Then the response status should be 201

    When I create a connection with the following properties:
      | name   | e2e-dup-conn                                                                                      |
      | type   | sqs                                                                                               |
      | config | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/other-queue", "region": "us-east-1"} |
    Then the response status should be 409

    # Cleanup the first connection
    When I delete the connection
    Then the response status should be 204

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
    And the connection should have audit timestamps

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

  Scenario: Update connection config
    When I create a connection with the following properties:
      | name   | e2e-conn-update-config                                                                            |
      | type   | sqs                                                                                               |
      | config | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/test-queue", "region": "us-east-1"} |
    Then the response status should be 201

    # Update config
    When I update the connection with the following properties:
      | config | {"queue_url": "https://sqs.eu-west-1.amazonaws.com/123456789/new-queue", "region": "eu-west-1"} |
    Then the response status should be 200
    And the connection config "queue_url" should be "https://sqs.eu-west-1.amazonaws.com/123456789/new-queue"
    And the connection config "region" should be "eu-west-1"

    # Verify update persisted
    When I get the connection by its ID
    Then the response status should be 200
    And the connection config "region" should be "eu-west-1"

    # Cleanup
    When I delete the connection
    Then the response status should be 204

  Scenario: List connections with offset pagination
    # Create multiple connections
    When I create a connection with the following properties:
      | name   | e2e-conn-page-a                                                                                   |
      | type   | sqs                                                                                               |
      | config | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/queue-a", "region": "us-east-1"}    |
    And I create a connection with the following properties:
      | name   | e2e-conn-page-b                                                                                   |
      | type   | sns                                                                                               |
      | config | {"topic_arn": "arn:aws:sns:us-east-1:123456789:topic-b", "region": "us-east-1"}                   |
    And I create a connection with the following properties:
      | name   | e2e-conn-page-c                                                                                   |
      | type   | s3                                                                                                |
      | config | {"bucket": "my-bucket", "region": "us-east-1"}                                                   |

    When I list connections with limit 2 and offset 0
    Then the response status should be 200
    And the connection list should have an "items" array
    And the connection list should have a "total" count of at least 3
    And the connection list "limit" should be 2
    And the connection list "offset" should be 0
    And the connection list "items" should contain at most 2 connections

    When I list connections with limit 2 and offset 2
    Then the response status should be 200
    And the connection list "offset" should be 2
    And the connection list "items" should contain at least 1 connection

    # Cleanup
    When I delete all connections with name prefix "e2e-conn-page-"

  Scenario: Create a connection with a secret manager reference
    # Create a Vault secret manager connection
    When I create a connection with the following properties:
      | name   | e2e-vault-sm                                                     |
      | type   | vault                                                            |
      | config | {"address": "https://vault.example.com", "mount": "secret"}     |
    Then the response status should be 201
    And the connection should have a "conn_" prefixed ID

    # Create an SQS connection referencing the secret manager
    When I create a connection with secret manager reference and the following properties:
      | name         | e2e-sqs-with-sm                                                                                   |
      | type         | sqs                                                                                               |
      | config       | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/secure-queue", "region": "us-east-1"} |
      | secret_names | ["aws-access-key", "aws-secret-key"]                                                              |
    Then the response status should be 201
    And the connection name should be "e2e-sqs-with-sm"
    And the connection secret_manager_connection_id should match the secret manager ID

    # Get and verify
    When I get the connection by its ID
    Then the response status should be 200
    And the connection secret_manager_connection_id should match the secret manager ID

    # Cleanup — delete referencing connection first
    When I delete the connection
    Then the response status should be 204
    When I delete the secret manager connection
    Then the response status should be 204

  Scenario: Referential integrity prevents deleting a secret manager connection referenced by another connection
    # Create a Vault secret manager connection
    When I create a connection with the following properties:
      | name   | e2e-vault-ref-check                                              |
      | type   | vault                                                            |
      | config | {"address": "https://vault.example.com", "mount": "secret"}     |
    Then the response status should be 201
    And the connection should have a "conn_" prefixed ID

    # Create an SQS connection referencing the secret manager
    When I create a connection with secret manager reference and the following properties:
      | name         | e2e-sqs-ref-check                                                                                 |
      | type         | sqs                                                                                               |
      | config       | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/ref-queue", "region": "us-east-1"} |
      | secret_names | ["aws-access-key"]                                                                                |
    Then the response status should be 201

    # Try to delete the secret manager — must fail with 409
    When I delete the secret manager connection
    Then the response status should be 409

    # Delete the referencing connection first
    When I delete the connection
    Then the response status should be 204

    # Now the secret manager can be deleted
    When I delete the secret manager connection
    Then the response status should be 204

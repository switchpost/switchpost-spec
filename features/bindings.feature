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

@bindings
Feature: Policy Binding Management
  As an API consumer
  I want to manage policy bindings for principals
  So that I can assign roles and scoped access to resources

  Background:
    Given a SwitchPost client with valid credentials
    And a principal exists with the following properties:
      | type | api_key               |
      | name | e2e-binding-principal |

  @smoke
  Scenario: Create, list, and delete a tenant-scoped binding
    # Create
    When I create a binding for the principal with the following properties:
      | role          | roles/switchpost.admin |
      | resource_type | tenant                 |
      | resource_id   | *                      |
    Then the response status should be 201
    And the binding should have a "rb_" prefixed ID
    And the binding role should be "roles/switchpost.admin"
    And the binding resource_type should be "tenant"
    And the binding resource_id should be "*"
    And the binding principal_id should match the principal ID
    And the binding should have created info with created_at and created_by

    # List
    When I list bindings for the principal
    Then the response status should be 200
    And the binding list should have an "items" array
    And the binding list "items" should contain at least 1 binding
    And the binding list should contain the created binding

    # Delete (standalone endpoint)
    When I delete the binding by its ID
    Then the response status should be 204

    # Verify deletion
    When I list bindings for the principal
    Then the response status should be 200
    And the binding list "items" should not contain the deleted binding

  Scenario: Create a task-scoped binding
    Given a task exists with the following properties:
      | name | e2e-binding-task |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I create a binding for the principal with the following properties:
      | role          | roles/switchpost.taskViewer |
      | resource_type | task                        |
      | resource_id   | <task_id>                   |
    Then the response status should be 201
    And the binding role should be "roles/switchpost.taskViewer"
    And the binding resource_type should be "task"
    And the binding resource_id should match the task ID

    # Cleanup
    When I delete the binding by its ID
    And I delete the task

  Scenario: Create multiple bindings for one principal
    When I create a binding for the principal with the following properties:
      | role          | roles/switchpost.admin |
      | resource_type | tenant                 |
      | resource_id   | *                      |
    And I create a binding for the principal with the following properties:
      | role          | roles/switchpost.taskViewer |
      | resource_type | tenant                      |
      | resource_id   | *                           |

    When I list bindings for the principal
    Then the response status should be 200
    And the binding list "items" should contain at least 2 bindings

    # Cleanup
    When I delete all bindings for the principal

  Scenario: Delete a non-existent binding returns 404
    When I delete a binding with ID "rb_nonexistent99999999"
    Then the response status should be 404

  Scenario: List bindings for a principal with no bindings returns empty list
    Given another principal exists with the following properties:
      | type | api_key          |
      | name | e2e-binding-empty |

    When I list bindings for the new principal
    Then the response status should be 200
    And the binding list "items" should be empty

    # Cleanup
    When I delete the new principal

  Scenario: Binding survives principal read (consistency check)
    When I create a binding for the principal with the following properties:
      | role          | roles/switchpost.admin |
      | resource_type | tenant                 |
      | resource_id   | *                      |
    Then the response status should be 201

    When I get the principal by its ID
    Then the response status should be 200

    When I list bindings for the principal
    Then the response status should be 200
    And the binding list "items" should contain at least 1 binding

    # Cleanup
    When I delete all bindings for the principal

  @cleanup
  Scenario: Cleanup principal
    When I delete the principal
    Then the response status should be 204

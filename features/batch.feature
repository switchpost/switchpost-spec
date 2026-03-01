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

@batch
Feature: Batch Run Submission
  As an API consumer
  I want to submit multiple runs in a single request
  So that I can efficiently schedule bulk work

  Background:
    Given a SwitchPost client with valid credentials
    And a task exists with the following properties:
      | name | e2e-batch-parent |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201

  @smoke
  Scenario: Submit a batch of runs
    When I submit a batch of runs for the task with items:
      | payload              |
      | {"order_id": "A001"} |
      | {"order_id": "A002"} |
      | {"order_id": "A003"} |
    Then the response status should be 202
    And the batch response should have an "items" array
    And the batch response "items" should contain 3 entries
    And each batch item should have an "id" string
    And each batch item should have a "status" string
    And each batch item should have a "created_at" timestamp

  Scenario: Submit a batch with a shared webhook URL
    When I submit a batch of runs for the task with:
      | webhook_url | https://httpbin.org/post |
    And the batch items are:
      | payload              |
      | {"order_id": "B001"} |
      | {"order_id": "B002"} |
    Then the response status should be 202
    And the batch response "items" should contain 2 entries

  Scenario: Submit a batch with per-item webhook URLs
    When I submit a batch of runs for the task with items:
      | payload              | webhook_url                    |
      | {"order_id": "C001"} | https://httpbin.org/post?cb=1  |
      | {"order_id": "C002"} | https://httpbin.org/post?cb=2  |
    Then the response status should be 202
    And the batch response "items" should contain 2 entries

  Scenario: Batch response includes failed array
    When I submit a batch of runs for the task with items:
      | payload              |
      | {"order_id": "E001"} |
      | {"order_id": "E002"} |
    Then the response status should be 202
    And the batch response should have an "items" array
    And the batch response should have a "failed" array

  Scenario: Submit an empty batch returns error
    When I submit a batch of runs for the task with no items
    Then the response status should be 400 or 422

  Scenario: Batch runs appear in run list
    When I submit a batch of runs for the task with items:
      | payload              |
      | {"order_id": "D001"} |
      | {"order_id": "D002"} |
    Then the response status should be 202

    When I list runs for the task
    Then the response status should be 200
    And the run list "items" should contain at least 2 runs

  @cleanup
  Scenario: Cleanup parent task
    When I delete the parent task
    Then the response status should be 204

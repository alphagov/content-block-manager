Feature: Create pension edition
  - So that I can publish a pension block
  - As an editor
  - I want to draft a pension edition

  Background:
    Given I am logged in
    And the organisation "Ministry of Example" exists
    And I visit the content block list page
    And I follow the link to create a new content block
    And I select "Pension"
    And I save and continue
    Then I am viewing the form to create a new pension edition

  Scenario: Editor can create a new pension edition
    When I fill the edition details correctly
    And I save and continue
    And I fill in the pension amount form correctly
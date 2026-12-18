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
    And I save and continue
    Then I see the pension pre publication review page

  Scenario: Editor can edit a first pension edition's metadata
    Given a pension edition exists in the 'draft' state
    And I am viewing the pension pre publication review page
    When I try to edit the metadata
    Then I see that the metadata has been updated
    When I try to edit the pension amount
    Then I see that the amount has been updated

  Scenario: Editor can edit and complete a draft edition from the show document page
    Given a pension edition exists in the 'draft' state
    And I am viewing the show document page for that pension edition
    When I click the link to complete the draft
    Then I see the edit "pension" metadata page
    When I try to update the title
    Then I see that the metadata has been updated

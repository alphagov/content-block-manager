When("I try to create a time period block with a non-unique title") do
  visit new_v2_time_period_edition_path
  select "Ministry of Example"
  fill_in("Time period name", with: V2::Edition.last.title)
  click_button("Save and continue")
end

Then(/^I should see an error message indicating that the title is not unique$/) do
  expect(page).to have_content(I18n.t("activerecord.errors.models.edition.title.not_unique"))
end

Then(/^the duplicate title validation check will have been skipped$/) do
  expect(page).to_not have_content(I18n.t("activerecord.errors.models.edition.title.not_unique"))
end

Given("there are time period blocks with the same title") do
  2.times do
    create(:v2_time_period_edition,
           title: "First Edition Title",
           lead_organisation_id: organisation_id,
           date_range: build(:v2_time_period_date_range))
  end
end

When("I edit the date range of one of the time period blocks") do
  edition = V2::Edition.where(title: "First Edition Title").last
  visit edit_v2_document_edition_date_range_path(edition.document, edition)
  click_button("Save and continue")
end

Then("I should not see an error message indicating that the title is not unique") do
  expect(page).to_not have_content(I18n.t("activerecord.errors.models.edition.title.not_unique"))
  expect(page).to have_content(I18n.t("v2.time_period_edition.update.success"))
end

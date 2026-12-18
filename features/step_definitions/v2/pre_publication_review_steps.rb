When("I am viewing the pre publication review page") do
  visit v2_document_edition_pre_publication_review_path(@time_period_edition.document, @time_period_edition)
end

When("I am viewing the pension pre publication review page") do
  visit v2_document_edition_pre_publication_review_path(@pension_edition.document, @pension_edition)
end

When("I confirm that the block details are correct and continue") do
  check I18n.t("v2.edition.pre_publication_review.confirm")
  click_on "Create"
end

When("I follow the link to edit the date range") do
  within(".govuk-summary-card", text: "Date range details") do
    click_link("Edit")
  end
end

When("I follow the link to edit the time period details") do
  within(".govuk-summary-card", text: "Time period details") do
    click_link("Edit")
  end
end

And("I see a notice that the update was successful") do
  within(".govuk-notification-banner--success") do
    expect(page).to have_content(I18n.t("v2.time_period_edition.update.success"))
  end
end

And("I see that the internal note is present on the review page") do
  within(".govuk-summary-card", text: "Notes") do
    expect(page).to have_selector(".govuk-summary-list__key", text: "Internal note")
    expect(page).to have_selector(".govuk-summary-list__value", text: "Internal note to GDS editors")
  end
end

And("I see that the change has been recorded as minor") do
  within(".govuk-summary-card", text: "Notes") do
    expect(page).to have_selector(".govuk-summary-list__key", text: "Do you need to tell users the content has changed?")
    expect(page).to have_selector(".govuk-summary-list__value", text: "No")
  end
end

And("I see that the change has been recorded as major") do
  within(".govuk-summary-card", text: "Notes") do
    expect(page).to have_selector(".govuk-summary-list__key", text: "Do you need to tell users the content has changed?")
    expect(page).to have_selector(".govuk-summary-list__value", text: "Yes")
  end
end

And("I see that the change note is present on the review page") do
  within(".govuk-summary-card", text: "Notes") do
    expect(page).to have_selector(".govuk-summary-list__key", text: "Public change note")
    expect(page).to have_selector(".govuk-summary-list__value", text: "Change note for external users")
  end
end

And("I see that no change note is present on the review page") do
  within(".govuk-summary-card", text: "Notes") do
    expect(page).not_to have_selector(".govuk-summary-list__key", text: "Public change note")
    expect(page).not_to have_selector(".govuk-summary-list__value", text: "Change note for external users")
  end
end

When("I follow the link to edit the internal note") do
  within(".govuk-summary-card", text: "Notes") do
    within(".govuk-summary-list__row", text: "Internal note") do
      click_link("Edit")
    end
  end
end

When("I follow the link to edit the change note") do
  within(".govuk-summary-card", text: "Notes") do
    within(".govuk-summary-list__row", text: "Public change note") do
      click_link("Edit")
    end
  end
end

When("I try to edit the metadata") do
  @updated_title = "Revised pension title"
  within(".govuk-summary-card", text: "Pension details") do
    click_link("Edit")
  end
  fill_in "edition[title]", with: @updated_title
  click_button "Save and continue"
end

Then("I see that the metadata has been updated") do
  within(".govuk-notification-banner--success") do
    expect(page).to have_content(I18n.t("v2.pension_edition.update.success"))
  end
  within(".govuk-summary-card", text: "Pension details") do
    expect(page).to have_selector(".govuk-summary-list__key", text: "Pension name")
    expect(page).to have_selector(".govuk-summary-list__value", text: @updated_title)
  end
end

When("I try to edit the pension amount") do
  @updated_amount = "999.77"
  within(".govuk-summary-card", text: "Amount details") do
    click_link("Edit")
  end
  fill_in "edition[pension_amount_attributes][amount]", with: @updated_amount
  click_button "Save and continue"
end

Then("I see that the amount has been updated") do
  within(".govuk-notification-banner--success") do
    expect(page).to have_content(I18n.t("v2.pension_edition.update.success"))
  end
  within(".govuk-summary-card", text: "Amount details") do
    expect(page).to have_selector(".govuk-summary-list__key", text: "Amount")
    expect(page).to have_selector(".govuk-summary-list__value", text: "£#{@updated_amount}")
  end
end

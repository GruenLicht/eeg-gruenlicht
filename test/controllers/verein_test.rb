require "test_helper"

# Die Website spricht nur mehr von einem Verein. Flugfeld und Sooß kommen nur noch
# im Hinweis des Impressums und in einem eigenen Abschnitt der Unterstützer vor.
class VereinTest < ActionDispatch::IntegrationTest
  BROWSER_HEADERS = {
    "User-Agent" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
  }.freeze

  def seite(pfad)
    get pfad, headers: BROWSER_HEADERS
    assert_response :success
    Nokogiri::HTML(response.body)
  end

  test "Startseite nennt eine EEG in der Einzahl" do
    body = seite(root_path).text.squish

    assert_includes body, "Unser Verein wurde 2025 gegründet und ist seit 2026 operativ."
    assert_includes body, "Regionale EEG (RC107602)"
    refute_match(/RC108113|RC108354|Flugfeld|Sooß/, body)
  end

  test "Impressum zeigt nur den Verein Bad Vöslau und den Hinweis zu den früheren Vereinen" do
    doc = seite(impressum_path)
    body = doc.text.squish

    assert_includes body, "1369683586"
    refute_match(/1608928219|1773880994/, body)
    assert_includes body, "Die EEGs Flugfeld und Sooß haben ihren Betrieb mit 30. November 2026 beendet, ihre Mitglieder sind seit Dezember 2026 Teil der EEG Grünes-Licht-Bad-Vöslau."
    refute_includes body, "aufgelöst"
    assert_empty doc.css("[role=tab]")

    pdf = doc.css("a[href^='/statuten/']").map { |a| a["href"] }
    assert_equal [ "/statuten/Statuten_EEG-GLV_260618.pdf" ], pdf
    assert File.exist?(Rails.root.join("public", pdf.first.delete_prefix("/")))
  end

  test "Unterstützer zeigt alle Zuwendungen, Flugfeld und Sooß gesammelt" do
    doc = seite(unterstuetzer_path)
    abschnitt = doc.at_css("#flugfeld-und-sooss").text.squish

    assert_empty doc.css("[role=tab]")
    assert_includes abschnitt, "wurden zurückgezahlt"
    assert_includes abschnitt, "lokale Energiegemeinschaft"
    refute_includes doc.text, "Frühere Vereine"
    assert_equal 2, abschnitt.scan("Die Grünen Bad Vöslau").size
    assert_equal 2, abschnitt.scan("Familie Fabianek").size
    assert_equal 1, abschnitt.scan("Familie Sztavinovszki").size
    assert_equal 1, abschnitt.scan("Familie Hein").size
    assert_equal 6, doc.css("#flugfeld-und-sooss .grid > div").size
    assert_includes doc.text, "EUR 45.000"
  end
end

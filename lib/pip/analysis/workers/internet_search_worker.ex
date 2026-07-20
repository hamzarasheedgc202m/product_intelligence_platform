defmodule Pip.Analysis.Workers.InternetSearchWorker do
  @moduledoc "Module 02 — Google Search Analysis (AI-knowledge fallback when search unavailable)"
  require Logger
  alias Pip.MarketResearch
  alias Pip.MarketResearch.Synthesizer

  def run(product_name, _run_id) do
    Logger.info("InternetSearchWorker: web research for #{product_name}")

    evidence =
      try do
        MarketResearch.search_internet(product_name)
      rescue
        e ->
          Logger.warning("InternetSearchWorker: search crashed: #{Exception.message(e)}")
          %{}
      end

    schema_prompt = """
    Return ONLY valid JSON for internet/web presence analysis of "#{product_name}" in Pakistan:
    {
      "online_presence_score": 78,
      "media_coverage_level": "moderate",
      "social_media_buzz": "growing",
      "health_trend_coverage": "moderately covered",
      "consumer_awareness_level": "moderate",
      "digital_marketing_opportunity": "good",
      "popular_search_terms_pakistan": ["#{product_name} Pakistan", "#{product_name} price", "buy #{product_name} online"],
      "content_sentiment": "positive",
      "influencer_interest": "moderate",
      "recipe_content_available": true,
      "youtube_videos_found": 45,
      "facebook_groups_active": true,
      "instagram_content": "growing",
      "news_articles_found": 12,
      "blog_posts_found": 28,
      "key_findings": "2-3 specific sentences about online presence for this product in Pakistan",
      "data_quality": "estimated",
      "data_confidence": 70
    }
    """

    {:ok, data} =
      Synthesizer.synthesize(product_name, "Google Search Analysis", evidence, schema_prompt)

    {:ok, data}
  end
end

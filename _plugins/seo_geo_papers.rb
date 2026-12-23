require 'bibtex'
require 'json'

module Jekyll
  class SeoGeoPapersGenerator < Generator
    safe true
    priority :low

    INTERNAL_BIB_KEYS = %w[
      abbr additional_info altmetric annotation award award_name bibtex_show
      blog code cvonly cvtype dataset dimensions google_scholar_id handle honor
      html inspirehep_id pdf poster preview selected slides supp video website
    ].freeze

    TOPIC_BUCKETS = [
      {
        id: 'llm-eval',
        title: 'LLM Evaluation, Diffusion LLMs & AI Safety',
        keys: %w[casu-etal-2027-diffusion]
      },
      {
        id: 'deepfake-forensics',
        title: 'Deepfake Forensics, Synthetic Media & Human Perception',
        keys: %w[
          leotta2026synthforensicsmultigeneratorbenchmarkdetecting
          https://doi.org/10.1155/hbe2/9977058
          bongini2025wildnewinthewildimage
          10.1145/3746027.3761983
          cassia2025deepfakeforensicanalysissource
          CASU2024301795
        ]
      },
      {
        id: 'clinical-ai',
        title: 'Clinical AI, Digital Health & Mental Health',
        keys: %w[
          11715963
          CASU2026100963
          10918742
          app14135889
          caponnetto2023user
        ]
      },
      {
        id: 'ml-regulation',
        title: 'Interpretable Machine Learning & AI Regulation',
        keys: %w[
          GIUSTI2026116594
          casu2026sistemi
        ]
      }
    ].freeze

    def generate(site)
      bib_path = File.join(site.source, '_bibliography', 'papers.bib')
      return unless File.exist?(bib_path)

      raw = File.read(bib_path, encoding: 'UTF-8')
      raw = raw.sub(/\A---\s*\n---\s*\n/, '')
      bib = BibTeX.parse(raw)

      site_url = site.config['url'].to_s.sub(%r{/\z}, '')
      baseurl = site.config['baseurl'].to_s
      base_origin = "#{site_url}#{baseurl}"

      papers = []
      bib.each do |entry|
        next unless entry.is_a?(BibTeX::Entry)
        next if entry['cvonly']&.to_s&.strip == 'true'

        papers << build_paper(entry, base_origin, site)
      end

      papers.sort_by! do |p|
        [-p['year_int'], -p['month_int'], -p['day_int'], p['title'].downcase]
      end

      person_schema = build_person_schema(site, base_origin)
      website_schema = build_website_schema(site, base_origin)
      selected_papers = papers.select { |p| p['selected'] }

      site.data['visible_papers'] = papers
      site.data['selected_papers_data'] = selected_papers
      site.data['person_schema'] = person_schema
      site.data['person_schema_json'] = JSON.generate(person_schema)
      site.data['website_schema_json'] = JSON.generate(website_schema)
      site.data['home_graph_json'] = JSON.generate(build_home_graph(site, base_origin, person_schema, website_schema, selected_papers))
      site.data['publications_graph_json'] = JSON.generate(build_publications_graph(site, base_origin, person_schema, website_schema, papers))

      emit_static_page(site, '', 'llms.txt', build_llms_txt(site, base_origin, papers))
      emit_static_page(site, '', 'llms-full.txt', build_llms_full_txt(site, base_origin, papers))
      emit_static_page(
        site,
        'publications',
        'papers.json',
        JSON.pretty_generate(build_publications_graph(site, base_origin, person_schema, website_schema, papers)) + "\n"
      )
    end

    private

    def clean_latex(str)
      return '' if str.nil?

      s = str.to_s.dup
      s.gsub!(/\\`\{?e\}?/, 'è')
      s.gsub!(/\\'\{?e\}?/, 'é')
      s.gsub!(/\\`\{?a\}?/, 'à')
      s.gsub!(/\\`\{?o\}?/, 'ò')
      s.gsub!(/\\`\{?u\}?/, 'ù')
      s.gsub!(/\\`\{?i\}?/, 'ì')
      s.gsub!(/\\&/, '&')
      s.gsub!(/\\%/, '%')
      s.gsub!(/\\_/ , '_')
      s.gsub!(/--/, '–')
      s.gsub!(/[{}]/, '')
      s.gsub!(/\s+/, ' ')
      s.strip
    end

    def strip_html(str)
      return '' if str.nil?

      str.to_s.gsub(/<[^>]+>/, '').gsub(/\s+/, ' ').strip
    end

    def extract_hrefs(str)
      return [] if str.nil?

      str.to_s.scan(/<a[^>]+href="([^"]+)"[^>]*>(.*?)<\/a>/i).map do |url, label|
        { 'url' => url, 'label' => strip_html(label) }
      end
    end

    def parse_keywords(str)
      return [] if str.nil? || str.to_s.strip.empty?

      seen = {}
      clean_latex(str).split(/[,;]/).map(&:strip).reject(&:empty?).each_with_object([]) do |kw, acc|
        key = kw.downcase
        next if seen[key]

        seen[key] = true
        acc << kw
      end
    end

    def parse_authors(entry)
      return [] unless entry.respond_to?(:author) && entry.author

      entry.author.map do |a|
        first = clean_latex(a.first.to_s)
        last = clean_latex(a.last.to_s).gsub(/[*∗†‡§¶‖&^]/, '').strip
        [first, last].reject(&:empty?).join(' ')
      end
    end

    def build_clean_bibtex(entry)
      lines = ["@#{entry.type}{#{entry.key},"]
      entry.fields.each do |k, v|
        key_str = k.to_s.downcase
        next if INTERNAL_BIB_KEYS.include?(key_str)
        val_str = v.to_s.strip
        next if val_str.empty?

        lines << "  #{key_str} = {#{val_str}},"
      end
      lines[-1] = lines[-1].sub(/,\z/, '') if lines.length > 1
      lines << '}'
      lines.join("\n")
    end

    def build_apa_citation(authors, year, title, venue, volume, number, pages, doi_url, arxiv_url)
      author_str =
        if authors.empty?
          ''
        elsif authors.length == 1
          authors.first
        elsif authors.length <= 7
          "#{authors[0..-2].join(', ')}, & #{authors.last}"
        else
          "#{authors[0..5].join(', ')}, ... #{authors.last}"
        end

      parts = []
      parts << "#{author_str} (#{year})." unless author_str.empty?
      parts << "#{title}."
      if venue && !venue.empty?
        v = venue.dup
        v << ", #{volume}" if volume && !volume.empty?
        v << "(#{number})" if number && !number.empty?
        v << ", #{pages}" if pages && !pages.empty?
        parts << "#{v}."
      end
      link = doi_url || arxiv_url
      parts << link if link
      parts.join(' ')
    end

    MONTH_MAP = {
      'jan' => 1, 'january' => 1, '1' => 1, '01' => 1,
      'feb' => 2, 'february' => 2, '2' => 2, '02' => 2,
      'mar' => 3, 'march' => 3, '3' => 3, '03' => 3,
      'apr' => 4, 'april' => 4, '4' => 4, '04' => 4,
      'may' => 5, '5' => 5, '05' => 5,
      'jun' => 6, 'june' => 6, '6' => 6, '06' => 6,
      'jul' => 7, 'july' => 7, '7' => 7, '07' => 7,
      'aug' => 8, 'august' => 8, '8' => 8, '08' => 8,
      'sep' => 9, 'sept' => 9, 'september' => 9, '9' => 9, '09' => 9,
      'oct' => 10, 'october' => 10, '10' => 10,
      'nov' => 11, 'november' => 11, '11' => 11,
      'dec' => 12, 'december' => 12, '12' => 12
    }.freeze

    def parse_month_int(val)
      return 0 if val.nil?

      MONTH_MAP[val.to_s.strip.downcase] || val.to_s.to_i
    end

    def build_paper(entry, base_origin, site)
      key = entry.key.to_s
      title = clean_latex(entry['title'])
      authors = parse_authors(entry)
      year_int = entry['year'].to_s.to_i
      month_int = parse_month_int(entry['month'])
      day_int = entry['day'].to_s.to_i

      date_published =
        if year_int > 0 && month_int.between?(1, 12) && day_int.between?(1, 31)
          format('%04d-%02d-%02d', year_int, month_int, day_int)
        elsif year_int > 0 && month_int.between?(1, 12)
          format('%04d-%02d', year_int, month_int)
        elsif year_int > 0
          format('%04d', year_int)
        else
          ''
        end

      doi = entry['doi'] ? entry['doi'].to_s.strip : ''
      doi_url = doi.empty? ? nil : "https://doi.org/#{doi}"
      arxiv = entry['arxiv'] ? entry['arxiv'].to_s.strip : ''
      arxiv_url = arxiv.empty? ? nil : "https://arxiv.org/abs/#{arxiv}"
      html_url = entry['html'] ? entry['html'].to_s.strip : ''
      html_url = nil if html_url.empty?
      website_url = entry['website'] ? entry['website'].to_s.strip : ''
      website_url = nil if website_url.empty?
      code_url = entry['code'] ? entry['code'].to_s.strip : ''
      code_url = nil if code_url.empty?
      dataset_url = entry['dataset'] ? entry['dataset'].to_s.strip : ''
      dataset_url = nil if dataset_url.empty?
      handle_url = entry['handle'] ? entry['handle'].to_s.strip : ''
      handle_url = nil if handle_url.empty?

      venue = clean_latex(entry['journal'] || entry['booktitle'])
      abbr = clean_latex(entry['abbr'])
      publisher = clean_latex(entry['publisher'])
      volume = clean_latex(entry['volume'])
      number = clean_latex(entry['number'])
      pages = clean_latex(entry['pages'] || entry['article-number'])
      issn = clean_latex(entry['issn'])
      isbn = clean_latex(entry['isbn'])
      note = clean_latex(entry['note'])
      abstract = clean_latex(entry['abstract'])
      keywords = parse_keywords(entry['keywords'])
      honor_raw = entry['honor']&.to_s
      honor_text = strip_html(honor_raw)
      honor_links = extract_hrefs(honor_raw)
      honor_url = honor_links.first&.dig('url')
      selected = entry['selected']&.to_s&.strip == 'true'

      cv_notes = site.data.dig('curriculum', 'pub_notes', key) || {}
      status_note = cv_notes['status'].to_s.strip
      impact_note = cv_notes['impact'].to_s.strip

      site_anchor_url = "#{base_origin}/publications/##{key}"
      canonical_url = doi_url || arxiv_url || handle_url || html_url || website_url || site_anchor_url
      same_as = [doi_url, arxiv_url, handle_url, html_url, website_url, code_url, dataset_url]
                  .compact.uniq.reject { |u| u == canonical_url }

      in_language = key == 'casu2026sistemi' ? 'it' : 'en'
      schema_type = entry.type.to_s.downcase == 'incollection' ? 'Chapter' : 'ScholarlyArticle'

      schema_authors = authors.map do |full_name|
        if full_name.casecmp('Mirko Casu').zero?
          { '@id' => "#{base_origin}/#person" }
        else
          { '@type' => 'Person', 'name' => full_name }
        end
      end

      identifiers = []
      unless doi.empty?
        identifiers << { '@type' => 'PropertyValue', 'propertyID' => 'DOI', 'value' => doi }
      end
      unless arxiv.empty?
        identifiers << { '@type' => 'PropertyValue', 'propertyID' => 'arXiv', 'value' => arxiv }
      end
      unless isbn.empty?
        identifiers << { '@type' => 'PropertyValue', 'propertyID' => 'ISBN', 'value' => isbn }
      end

      is_part_of = nil
      unless venue.empty?
        if schema_type == 'Chapter'
          is_part_of = { '@type' => 'Book', 'name' => venue }
          is_part_of['isbn'] = isbn unless isbn.empty?
        else
          is_part_of = { '@type' => 'Periodical', 'name' => venue }
          is_part_of['issn'] = issn unless issn.empty?
        end
        is_part_of['publisher'] = { '@type' => 'Organization', 'name' => publisher } unless publisher.empty?
      end

      schema = {
        '@type' => schema_type,
        '@id' => site_anchor_url,
        'headline' => title,
        'name' => title,
        'author' => schema_authors,
        'url' => canonical_url,
        'mainEntityOfPage' => site_anchor_url,
        'inLanguage' => in_language
      }
      schema['alternateName'] = note.sub(/\AEnglish:\s*/i, '') if note.start_with?('English:')
      schema['datePublished'] = date_published unless date_published.empty?
      schema['abstract'] = abstract unless abstract.empty?
      schema['description'] = abstract unless abstract.empty?
      schema['keywords'] = keywords unless keywords.empty?
      schema['isPartOf'] = is_part_of if is_part_of
      schema['publisher'] = { '@type' => 'Organization', 'name' => publisher } unless publisher.empty?
      schema['pagination'] = pages unless pages.empty?
      schema['identifier'] = identifiers unless identifiers.empty?
      schema['sameAs'] = same_as unless same_as.empty?
      schema['award'] = honor_text unless honor_text.empty?
      if code_url
        schema['codeRepository'] = code_url
      end
      if dataset_url
        schema['isBasedOn'] = { '@type' => 'Dataset', 'url' => dataset_url }
      end
      if honor_links.length == 1
        schema['subjectOf'] = { '@type' => 'WebPage', 'url' => honor_links.first['url'], 'name' => honor_text }
      elsif honor_links.length > 1
        schema['subjectOf'] = honor_links.map do |lnk|
          { '@type' => 'WebPage', 'url' => lnk['url'], 'name' => lnk['label'].empty? ? honor_text : lnk['label'] }
        end
      end

      {
        'key' => key,
        'type' => entry.type.to_s.downcase,
        'schema_type' => schema_type,
        'title' => title,
        'authors' => authors,
        'year' => year_int > 0 ? year_int.to_s : '',
        'year_int' => year_int,
        'month_int' => month_int,
        'day_int' => day_int,
        'date_published' => date_published,
        'venue' => venue,
        'abbr' => abbr,
        'publisher' => publisher,
        'volume' => volume,
        'number' => number,
        'pages' => pages,
        'doi' => doi,
        'doi_url' => doi_url,
        'arxiv' => arxiv,
        'arxiv_url' => arxiv_url,
        'html_url' => html_url,
        'website_url' => website_url,
        'code_url' => code_url,
        'dataset_url' => dataset_url,
        'handle_url' => handle_url,
        'canonical_url' => canonical_url,
        'site_anchor_url' => site_anchor_url,
        'keywords' => keywords,
        'abstract' => abstract,
        'note' => note,
        'honor_text' => honor_text,
        'honor_url' => honor_url,
        'honor_links' => honor_links,
        'status_note' => status_note,
        'impact_note' => impact_note,
        'selected' => selected,
        'in_language' => in_language,
        'apa_citation' => build_apa_citation(authors, year_int, title, venue, volume, number, pages, doi_url, arxiv_url),
        'bibtex' => build_clean_bibtex(entry),
        'schema' => schema
      }
    end

    def build_person_schema(site, base_origin)
      socials = site.data['socials'] || {}
      same_as = [
        'https://orcid.org/0000-0001-6975-2241',
        'https://www.scopus.com/authid/detail.uri?authorId=57374838700'
      ]
      same_as << "https://scholar.google.com/citations?user=#{socials['scholar_userid']}" if socials['scholar_userid']
      same_as << "https://github.com/#{socials['github_username']}" if socials['github_username']
      same_as << "https://huggingface.co/#{socials['huggingface_username']}" if socials['huggingface_username']
      same_as << "https://www.linkedin.com/in/#{socials['linkedin_username']}" if socials['linkedin_username']
      same_as.uniq!

      {
        '@type' => 'Person',
        '@id' => "#{base_origin}/#person",
        'name' => 'Mirko Casu',
        'givenName' => 'Mirko',
        'familyName' => 'Casu',
        'url' => "#{base_origin}/",
        'image' => "#{base_origin}/assets/img/prof_pic5.webp",
        'email' => 'mailto:mirko.casu@live.it',
        'jobTitle' => 'AI Research Engineer and Licensed Psychologist',
        'description' => 'AI Research Engineer at Eternal Tech, PhD candidate in Computer Science at the University of Catania (IPLab), former visiting doctoral researcher at EPFL (MINTS Lab), and licensed clinical psychologist. Researches LLM evaluation and diffusion LLM judges, AI safety, deepfake and synthetic-media forensics, impostor bias, and clinical AI for mental health.',
        'identifier' => {
          '@type' => 'PropertyValue',
          'propertyID' => 'ORCID',
          'value' => '0000-0001-6975-2241',
          'url' => 'https://orcid.org/0000-0001-6975-2241'
        },
        'sameAs' => same_as,
        'affiliation' => [
          {
            '@type' => 'Organization',
            'name' => 'Eternal Tech',
            'url' => 'https://www.eternaltech.ai/'
          },
          {
            '@type' => 'CollegeOrUniversity',
            'name' => 'University of Catania',
            'department' => {
              '@type' => 'Organization',
              'name' => 'IPLab, Department of Mathematics and Computer Science',
              'url' => 'https://iplab.dmi.unict.it/'
            },
            'url' => 'https://www.unict.it/en'
          }
        ],
        'alumniOf' => [
          {
            '@type' => 'CollegeOrUniversity',
            'name' => 'University of Catania',
            'url' => 'https://www.unict.it/en'
          },
          {
            '@type' => 'CollegeOrUniversity',
            'name' => 'University of Sassari',
            'url' => 'https://www.uniss.it/en'
          }
        ],
        'knowsAbout' => [
          'LLM-as-a-Judge',
          'Diffusion Large Language Models',
          'Paradigm Bias in LLM Evaluation',
          'AI Evaluation and AI Safety',
          'LLM Quantization and On-Device Inference (MLX, MXFP4)',
          'Deepfake Detection and Synthetic Media Forensics',
          'Impostor Bias',
          'Automation Bias',
          'Cognitive Biases in Human-AI Interaction',
          'AI Chatbots for Mental Health',
          'Digital Health and Clinical AI',
          'Eating Disorders Digital Interventions',
          'Wearable Smoking Detection and Cessation',
          'On-Device Autism Spectrum Disorder Screening',
          'Interpretable Machine Learning for Fraud Detection',
          'EU AI Act High-Risk AI Systems'
        ]
      }
    end

    def build_website_schema(site, base_origin)
      {
        '@type' => 'WebSite',
        '@id' => "#{base_origin}/#website",
        'url' => "#{base_origin}/",
        'name' => 'Mirko Casu',
        'description' => site.config['description'].to_s.strip,
        'inLanguage' => 'en',
        'author' => { '@id' => "#{base_origin}/#person" },
        'publisher' => { '@id' => "#{base_origin}/#person" }
      }
    end

    def build_home_graph(site, base_origin, person_schema, website_schema, selected_papers)
      {
        '@context' => 'https://schema.org',
        '@graph' => [
          person_schema,
          website_schema,
          {
            '@type' => 'ProfilePage',
            '@id' => "#{base_origin}/#profilepage",
            'url' => "#{base_origin}/",
            'name' => 'Mirko Casu | AI Researcher & Psychologist',
            'description' => site.config['description'].to_s.strip,
            'isPartOf' => { '@id' => "#{base_origin}/#website" },
            'mainEntity' => { '@id' => "#{base_origin}/#person" },
            'about' => { '@id' => "#{base_origin}/#person" },
            'hasPart' => selected_papers.map { |p| p['schema'] }
          }
        ]
      }
    end

    def build_publications_graph(_site, base_origin, person_schema, website_schema, papers)
      item_list_elements = papers.each_with_index.map do |p, idx|
        {
          '@type' => 'ListItem',
          'position' => idx + 1,
          'url' => p['canonical_url'],
          'item' => p['schema']
        }
      end

      {
        '@context' => 'https://schema.org',
        '@graph' => [
          person_schema,
          website_schema,
          {
            '@type' => 'CollectionPage',
            '@id' => "#{base_origin}/publications/#collection",
            'url' => "#{base_origin}/publications/",
            'name' => 'Publications | Mirko Casu',
            'description' => 'Peer-reviewed research papers, conference proceedings, and book chapters by Mirko Casu on diffusion LLM judges, AI safety, deepfake forensics, impostor bias, clinical AI, and digital mental health.',
            'isPartOf' => { '@id' => "#{base_origin}/#website" },
            'about' => { '@id' => "#{base_origin}/#person" },
            'mainEntity' => {
              '@type' => 'ItemList',
              'name' => 'Published Papers by Mirko Casu',
              'numberOfItems' => papers.length,
              'itemListOrder' => 'https://schema.org/ItemListOrderDescending',
              'itemListElement' => item_list_elements
            }
          }
        ]
      }
    end

    def group_papers_by_topic(papers)
      by_key = papers.each_with_object({}) { |p, h| h[p['key']] = p }
      used = {}
      groups = []

      TOPIC_BUCKETS.each do |bucket|
        items = bucket[:keys].map { |k| by_key[k] }.compact
        next if items.empty?

        items.each { |p| used[p['key']] = true }
        groups << { title: bucket[:title], items: items }
      end

      leftovers = papers.reject { |p| used[p['key']] }
      groups << { title: 'Additional Publications', items: leftovers } unless leftovers.empty?
      groups
    end

    def build_llms_txt(_site, base_origin, papers)
      groups = group_papers_by_topic(papers)
      lines = []
      lines << '# Mirko Casu'
      lines << ''
      lines << '> AI Research Engineer at Eternal Tech, PhD candidate in Computer Science at the University of Catania (IPLab), former visiting doctoral researcher at EPFL (MINTS Lab), and licensed clinical psychologist. Research focuses on LLM evaluation and diffusion LLM judges, AI safety, synthetic-media and deepfake forensics, cognitive biases in human-AI interaction (impostor bias, automation bias), and clinical AI for mental health.'
      lines << ''
      lines << '## Canonical Profiles & Machine-Readable Endpoints'
      lines << ''
      lines << "- [Homepage & Bio](#{base_origin}/): Overview, news, and selected publications."
      lines << "- [Publications List](#{base_origin}/publications/): Full curated catalog of #{papers.length} peer-reviewed papers and book chapters."
      lines << "- [Complete Research Dossier (llms-full.txt)](#{base_origin}/llms-full.txt): Full abstracts, authors, DOIs, arXiv links, code repositories, datasets, and BibTeX citations for all #{papers.length} published works."
      lines << "- [Structured Publications Catalog (JSON-LD)](#{base_origin}/publications/papers.json): Schema.org CollectionPage and ScholarlyArticle graph."
      lines << "- [Academic CV](#{base_origin}/cv/): Education, experience, publications, open-source releases, and service."
      lines << '- [ORCID (0000-0001-6975-2241)](https://orcid.org/0000-0001-6975-2241): Authoritative researcher identifier.'
      lines << '- [Google Scholar](https://scholar.google.com/citations?user=zpZZ3X4AAAAJ): Citation profile and publication metrics.'
      lines << '- [GitHub](https://github.com/mirkocasu): Open-source research code and tools.'
      lines << '- [Hugging Face](https://huggingface.co/m1rkocasu): Open datasets and MLX/NVFP4 quantized models (Apertus 1.5 8B, LLaDA 2, A (Mid)journey dataset).'
      lines << '- [LinkedIn](https://www.linkedin.com/in/m1rkocasu): Professional profile.'
      lines << ''
      lines << '## Published Papers by Research Area'

      groups.each do |group|
        lines << ''
        lines << "### #{group[:title]}"
        lines << ''
        group[:items].each do |p|
          meta = []
          meta << p['venue'] unless p['venue'].empty?
          meta << p['year'] unless p['year'].empty?
          meta << p['honor_text'] unless p['honor_text'].empty?
          extra_links = []
          extra_links << "[DOI](#{p['doi_url']})" if p['doi_url']
          extra_links << "[arXiv](#{p['arxiv_url']})" if p['arxiv_url']
          extra_links << "[Project Page](#{p['website_url']})" if p['website_url'] && p['website_url'] != p['canonical_url']
          extra_links << "[Code](#{p['code_url']})" if p['code_url']
          extra_links << "[Dataset](#{p['dataset_url']})" if p['dataset_url']
          extra_links << "[Site Entry](#{p['site_anchor_url']})"
          first_sentence = p['abstract'].split(/(?<=[.!?])\s+/).first.to_s
          summary = first_sentence.empty? ? p['note'] : first_sentence
          lines << "- [#{p['title']}](#{p['canonical_url']}) (#{meta.join(', ')}): #{summary} Links: #{extra_links.join(' · ')}"
        end
      end

      lines << ''
      lines << '## Open-Source Models, Datasets & Software'
      lines << ''
      lines << "- [Apertus v1.5 8B MLX Family (Multimodal & Text-Only)](https://huggingface.co/collections/m1rkocasu/apertus-v15-8b-mlx): 12 Apple silicon MLX quantizations of Swiss AI's Apertus 1.5 8B ([multimodal collection](https://huggingface.co/collections/m1rkocasu/apertus-v15-8b-mlx), [text-only collection](https://huggingface.co/collections/m1rkocasu/apertus-v15-8b-text-mlx), flagship [MXFP4 v2](https://huggingface.co/m1rkocasu/Apertus-v1.5-8B-text-MLX-mxfp4)). Listed first in the [official Apertus MLX guide](https://apertus-ai.org/docs/guides/mlx/) and featured in the [official Apertus LM Studio guide](https://apertus-ai.org/docs/user/lmstudio/#installation)."
      lines << '- [Diffusion LLMs as Judges (Code & Verdicts)](https://github.com/epfl-mints/dllms-as-judges): Evaluation code, verdicts, and anonymized annotations for the EACL 2027 paper.'
      lines << '- [SynthForensics (Dataset & Benchmark)](https://github.com/rorobertostring/SynthForensics): 20,445 people-centric synthetic videos from 15 T2V/I2V generators (NeurIPS 2026).'
      lines << '- [A (Mid)journey Through Reality (Dataset)](https://huggingface.co/datasets/m1rkocasu/a-mid-journey-through-reality): 75 stimuli, 11,170 human judgments, and Grad-CAM maps studying impostor bias and automation bias.'
      lines << '- [ASD Screening Android App](https://github.com/spatam/ASD-Screening-Android-APP): Open-source on-device autism screening Android app and distilled MobileNetV3 ONNX model (IEEE OJCS 2026).'
      lines << '- [WILD Dataset](https://www.kaggle.com/datasets/pietrob92/wild-in-the-wild-image-linkage-dataset): 20,000 synthetic images from 20 commercial generators for source attribution (IJCNN 2025).'
      lines << '- [VAEGAN-CPAC](https://github.com/claudiunderthehood/VAEGAN-CPAC): Causal Prototype Attention Classifier for interpretable fraud detection (Knowledge-Based Systems 2026).'
      lines << '- [AADD-2025 Benchmark](https://github.com/mfs-iplab/aadd-2025): Adversarial Attacks on Deepfake Detectors challenge benchmark (ACM Multimedia 2025).'
      lines << ''
      lines.join("\n")
    end

    def build_llms_full_txt(_site, base_origin, papers)
      groups = group_papers_by_topic(papers)
      lines = []
      lines << '# Mirko Casu | Complete Published Research Dossier'
      lines << ''
      lines << 'Canonical Website: https://mirkocasu.github.io/'
      lines << 'Publications Page: https://mirkocasu.github.io/publications/'
      lines << 'Structured JSON-LD Catalog: https://mirkocasu.github.io/publications/papers.json'
      lines << 'ORCID: https://orcid.org/0000-0001-6975-2241'
      lines << 'Google Scholar: https://scholar.google.com/citations?user=zpZZ3X4AAAAJ'
      lines << 'Scopus: https://www.scopus.com/authid/detail.uri?authorId=57374838700'
      lines << 'GitHub: https://github.com/mirkocasu'
      lines << 'Hugging Face: https://huggingface.co/m1rkocasu'
      lines << 'Featured Open-Source Releases: Apertus v1.5 8B MLX multimodal (https://huggingface.co/collections/m1rkocasu/apertus-v15-8b-mlx) and text-only (https://huggingface.co/collections/m1rkocasu/apertus-v15-8b-text-mlx) collections — listed in the official Apertus MLX guide (https://apertus-ai.org/docs/guides/mlx/) and LM Studio guide (https://apertus-ai.org/docs/user/lmstudio/#installation)'
      lines << 'Contact: mirko.casu@live.it'
      lines << ''
      lines << '## Researcher Profile'
      lines << ''
      lines << 'Mirko Casu is an AI Research Engineer at Eternal Tech, a PhD candidate in Computer Science at the University of Catania (IPLab, SAMOTHRACE project), a former Visiting Doctoral Researcher at EPFL (MINTS Lab, supervised by Prof. Andrea Cavallaro), and a licensed clinical psychologist (MSc Clinical Psychology, University of Catania; BSc Psychological Sciences, University of Sassari). His interdisciplinary research combines computer science and psychology to design and evaluate AI systems that observe, imitate, or judge human behaviour across four areas: (1) LLM evaluation, diffusion large language models as judges, and AI safety; (2) deepfake forensics, synthetic media detection/attribution benchmarks, and human cognitive biases (introducing and empirically validating the Impostor Bias); (3) clinical AI and digital health for mental health, eating disorders, smoking cessation, and on-device autism screening; and (4) interpretable machine learning and EU AI Act regulation.'
      lines << ''
      lines << "## Published Works (#{papers.length} Curated Publications)"

      groups.each do |group|
        lines << ''
        lines << "### #{group[:title]}"

        group[:items].each do |p|
          lines << ''
          lines << "#### #{p['title']}"
          lines << ''
          lines << "- **Authors:** #{p['authors'].join(', ')}"
          lines << "- **Venue:** #{p['venue']} (#{p['year']})" unless p['venue'].empty?
          lines << "- **Publication Date:** #{p['date_published']}" unless p['date_published'].empty?
          lines << "- **Status:** #{p['status_note']}" unless p['status_note'].empty?
          lines << "- **Canonical URL:** #{p['canonical_url']}"
          lines << "- **Site Anchor:** #{p['site_anchor_url']}"
          lines << "- **DOI:** #{p['doi_url']}" if p['doi_url']
          lines << "- **arXiv:** #{p['arxiv_url']}" if p['arxiv_url']
          lines << "- **Institutional Handle:** #{p['handle_url']}" if p['handle_url']
          lines << "- **Project Page:** #{p['website_url']}" if p['website_url']
          lines << "- **Code / Benchmark Repository:** #{p['code_url']}" if p['code_url']
          lines << "- **Open Dataset:** #{p['dataset_url']}" if p['dataset_url']
          unless p['honor_text'].empty?
            links = p['honor_links'] || []
            honor_line =
              if links.empty?
                p['honor_text']
              else
                refs = links.map { |l| l['label'].empty? ? l['url'] : "#{l['label']}: #{l['url']}" }.join('; ')
                "#{p['honor_text']} (#{refs})"
              end
            lines << "- **Recognition / Impact:** #{honor_line}"
          end
          unless p['impact_note'].empty?
            lines << "- **Notable Details:** #{p['impact_note']}"
          end
          lines << "- **Keywords / Topics:** #{p['keywords'].join(', ')}" unless p['keywords'].empty?
          unless p['abstract'].empty?
            lines << ''
            lines << '**Abstract:**'
            lines << p['abstract']
          end
          lines << ''
          lines << "**APA Citation:** #{p['apa_citation']}"
          lines << ''
          lines << '```bibtex'
          lines << p['bibtex']
          lines << '```'
        end
      end

      lines << ''
      lines.join("\n")
    end

    def emit_static_page(site, dir, name, content)
      page = Jekyll::PageWithoutAFile.new(site, site.source, dir, name)
      page.content = content
      page.data['layout'] = nil
      page.data['sitemap'] = false
      site.pages << page
    end
  end
end

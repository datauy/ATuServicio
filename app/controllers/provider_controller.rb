class ProviderController < ApplicationController
  before_action :get_states

  def get_states
    @states = Zone.where(ztype: 'Departamento').pluck(:name, :id)
  end
  def details
    @headers = 1
    p = Provider.find(params[:id])
    if p.present?
      @s = []
      Section.where(is_active: true).order(:weight).each do |s|
        data = []
        case s.name
        when 'general'
          data = p.provider_data.find_by(year: s.year, period: s.period)
        end
        section = s.serializable_hash
        section['data'] = data
        @s.push(section) 
      end
      @providers = [p]
    else
      render :file => "#{Rails.root}/public/404.html",  :status => 404
    end
  end

  def compare
    @headers = 1
    provs = []
    for id in 1..3 do
      provs.push(params[:"id#{id}"]) if params[:"id#{id}"].present?
    end
    @pids = provs
    @providers = Provider.where(slug: provs).order(:short_name)
    logger.debug "\n\n PRoviders: #{@providers.inspect}"
    @prices_max = ProviderPrice.includes(:price).group('price.ptype').maximum(:value)
    country_zone = Zone.find_by(ztype: 'País')
    @sites = Site.new.get_map_sites(provs)
    if @providers.length > 0
      @s = []
      Section.where(is_active: true).order(:weight).each do |s|
        data = []
        @providers.each do |p|
          case s.name
          when 'general'
            datum = p.provider_data.find_by(year: s.year, period: s.period)
          when 'prices'
            datum = {fonasa:{}, no_fonasa: {}}
            p.provider_prices.where(year: s.year, period: s.period).each do |pp|
              if pp.fonasa
                datum[:fonasa][pp.price_id] = pp.value
              else
                datum[:no_fonasa][pp.price_id] = pp.value
              end
            end
          when 'goals', 'rrhh', 'rrhh_cad'
            datum = p.provider_indicators.
            includes(:indicator).
            where('indicator.section_id': s.id, year: s.year, period: s.period, zone_id: country_zone.id).
            pluck(:indicator_id, :value).to_h
          when 'specialists'
            datum = p.provider_specialists.
            where( year: s.year, period: s.period, zone_id: country_zone.id).
            pluck(:speciality_id, :value).to_h
          when 'sites'
            datum = p.sites.group(:state_id).count
          end
          data.push(datum)
        end
        section = s.serializable_hash
        section['data'] = data
        @s.push(section)
      end
    end
  end
  #
  def get_state_data
    @providers = params[:providers].split(',')
    zone_id = Zone.find_by(ztype: 'País').id
    if params[:departamento].present?
      zone_id = params[:departamento]
    end
    specSection = Section.find_by(name: 'specialists')
    rrhhSection = Section.find_by(name: 'rrhh')
    specData = {data:[], name: 'specialists'}.stringify_keys
    rrhhData = {data:[], name: 'rrhh', 'id': rrhhSection.id}.stringify_keys 
    Provider.where(slug: @providers).order(:short_name).each do |p|
      rrhhData['data'].push(p.provider_indicators.
      includes(:indicator).
      where('indicator.section_id': rrhhSection.id, year: rrhhSection.year, period: rrhhSection.period, zone_id: zone_id).
      pluck(:indicator_id, :value).to_h)
      specData['data'].push(p.provider_specialists.
      where( year: specSection.year, period: specSection.period, zone_id: zone_id).
      pluck(:speciality_id, :value).to_h)
    end
    @sections = [rrhhData, specData]
    respond_to do |format|
      format.turbo_stream
    end
  end
  #
  def search
    @type = 'summary'
    @prices_max = ProviderPrice.includes(:price).group('price.ptype').maximum(:value)
    if params[:name].present?
      @providers = Provider.search(params[:name])
    else
      @providers = Provider.where(active: true)
    end
    if params[:state].present? && params[:state] != '0'
        @providers = @providers.includes(:sites).where("sites.state_id": params[:state])
        logger.debug "PROVIDERS SEARCH #{@providers}"
    end
    @providers = @providers.order(:short_name)
    @page = 0
    if params[:page].present?
      @page = params[:page].to_i
    end
    limit = 10
    offset = @page*limit
    @providers = @providers.offset(offset).limit(limit)
    if params[:type].nil? || params[:type] != 'summary'
      @type = 'list'
      @providers = @providers.pluck(:slug, :short_name).to_h
    else
      @sections = Section.where(is_home_card: true, is_active: true).order(:weight)
    end
    logger.debug " SEARCH RES: #{@providers.inspect}"
    respond_to do |format|
      format.turbo_stream
    end
  end

  def get_summary
    @errors = []
    @provider = Provider.find_by(slug: params[:id])
    respond_to do |format|
      format.turbo_stream
    end
  end
end

<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Consignment# <xsl:value-of select="number"/> has been dispatched <xsl:if test="quote-reference-number != ''"> for request <xsl:value-of select="quote-reference-number"/></xsl:if>

Details of the dispatched consignment are as below.

Service Provider      : <xsl:value-of select="service-provider-name"/>
Shipper               : <xsl:value-of select="shipper-name"/>
Invoice Number        : <xsl:value-of select="invoice-number"/>
Origin                : <xsl:value-of select="origin"/>
Destination           : <xsl:value-of select="destination"/>
Service               : <xsl:value-of select="service-name"/>
Total weight          : <xsl:value-of select="weight"/>&#160;<xsl:value-of select="weight-measure"/>

<xsl:if test="is-full-load = 'true'">
Trailer Type          : <xsl:value-of select="truck-details"/>
Trailer No            : <xsl:value-of select="pickup-vehicle-number"/>
</xsl:if>

Dispatch Date         : <xsl:value-of select="occcured-at"/>
ETA                   : <xsl:value-of select="current-eta"/>
</xsl:template>
</xsl:stylesheet>

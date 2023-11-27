<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Consignment# <xsl:value-of select="number"/> has been delivery appointment for request <xsl:value-of select="quote-reference-number"/>.

Details of new consignment are as below.

Service Provider      : <xsl:value-of select="service-provider-name"/>
Shipper               : <xsl:value-of select="shipper-name"/>
Origin                : <xsl:value-of select="origin"/>
Destination           : <xsl:value-of select="destination"/>
Service               : <xsl:value-of select="service-name"/>
Ready for pickup date : <xsl:value-of select="ready-for-pickup-at"/>
Total weight          : <xsl:value-of select="weight"/>&#160;<xsl:value-of select="weight-measure"/>
<xsl:if test="is-full-load = 'true'">
Type of Vehicle       : <xsl:value-of select="truck-category-name"/>
</xsl:if>
</xsl:template>
</xsl:stylesheet>

<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

LR# <xsl:value-of select="number"/> has been reached to delivery branch.

Details of the consignment

Service Provider      : <xsl:value-of select="service-provider-name"/>
Shipper               : <xsl:value-of select="shipper-name"/>
Origin                : <xsl:value-of select="origin"/>
Destination           : <xsl:value-of select="destination"/>
Service               : <xsl:value-of select="service-name"/>
Total weight          : <xsl:value-of select="weight"/>&#160;<xsl:value-of select="weight-measure"/>
<xsl:if test="is-full-load = 'true'">
Type of Vehicle       : <xsl:value-of select="truck-category-name"/>
Trailer No            : <xsl:value-of select="pickup-vehicle-number"/>
</xsl:if>

Dispatch Date         : <xsl:value-of select="dispatch-date"/>
ETA                   : <xsl:value-of select="current-eta"/>
</xsl:template>
</xsl:stylesheet>

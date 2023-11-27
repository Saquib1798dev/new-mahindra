<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Challan# <xsl:value-of select="number"/> has been delivered.

Details of the Challan

Service Provider      : <xsl:value-of select="service-provider-name"/>
Origin                : <xsl:value-of select="consignor-city"/>
Destination           : <xsl:value-of select="consignee-city"/>
Service               : <xsl:value-of select="service-name"/>
Total weight          : <xsl:value-of select="weight"/>&#160;<xsl:value-of select="weight-measure"/>
<xsl:if test="is-full-load = 'true'">
Type of Vehicle       : <xsl:value-of select="truck-category-name"/>
Trailer No            : <xsl:value-of select="pickup-vehicle-number"/>
</xsl:if>

Dispatch Date         : <xsl:value-of select="dispatch-date"/>
ETA                   : <xsl:value-of select="current-eta"/>
Delivery Date         : <xsl:value-of select="delivered-at"/>
Delivered to contact name : <xsl:value-of select="delivered-to-contact-name"/>
</xsl:template>
</xsl:stylesheet>

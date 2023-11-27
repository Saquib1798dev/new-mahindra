<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Consignment# <xsl:value-of select="number"/> has Recorded Vehicle Reached At <b><xsl:value-of select="event-location"/>.</b>

Details of consignment are as below.

Service Provider      : <xsl:value-of select="service-provider-name"/>
Origin                : <xsl:value-of select="destination"/>
Destination           : <xsl:value-of select="service-name"/>
Service               : <xsl:value-of select="origin"/>
Total weight          : <xsl:value-of select="weight"/>&#160;<xsl:value-of select="weight-measure"/>
<xsl:if test="is-full-load = 'true'">
Type of Vehicle       : <xsl:value-of select="truck-category-name"/>
</xsl:if>
</xsl:template>
</xsl:stylesheet>

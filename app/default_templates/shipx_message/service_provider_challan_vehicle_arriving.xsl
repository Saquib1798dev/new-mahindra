<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Vehicle <xsl:value-of select="pickup-vehicle-number"/> is Arriving to <xsl:value-of select="event-location"/>&#160;&#160;for VHC# <xsl:value-of select="number"/>

Details of challan are as below:

Service Provider      : <xsl:value-of select="service-provider-name"/>
Shipper               : <xsl:value-of select="shipper-name"/>
Origin                : <xsl:value-of select="origin"/>
Destination           : <xsl:value-of select="destination"/>
Total weight          : <xsl:value-of select="weight"/>&#160;<xsl:value-of select="weight-measure"/>
<xsl:if test="is-full-load = 'true'">
Vehicle Type       : <xsl:value-of select="truck-details"/>
</xsl:if>
</xsl:template>
</xsl:stylesheet>
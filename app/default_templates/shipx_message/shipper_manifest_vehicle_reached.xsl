<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable"> 
Hello,

Trip # <xsl:value-of select="number"/> have reached <xsl:value-of select="event-location"/> on <xsl:value-of select="reached-at"/>

Details of dispatch are as below.

Service Provider      : <xsl:value-of select="service-provider-name"/>
Origin                : <xsl:value-of select="origin-facility-name"/>
Destination           : <xsl:value-of select="final-destination-facility-name"/>
Vehicle #      				: <xsl:value-of select="vehicle-number"/>

</xsl:template>
</xsl:stylesheet>

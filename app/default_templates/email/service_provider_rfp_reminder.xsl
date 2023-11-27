<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/rfp">
Hello,

Following RFP is awaiting your response.

Requester : <xsl:value-of select="requester-name"/>
RFP       : <xsl:value-of select="reference"/>
Due at    : <xsl:value-of select="due-at"/>

<xsl:value-of select="custom-message"/>

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>

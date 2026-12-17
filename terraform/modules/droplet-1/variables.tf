variable "droplet_name" {
  description = "Name of the droplet and initial hostname."
  type        = string
  default     = "west-gate-1"
}

variable "region" {
  description = "DigitalOcean region where the droplet will be created."
  type        = string
  default     = "nyc3"
}

variable "image" {
  description = "Droplet image of the chosen OS."
  type        = string
  default     = "debian-13-x64"
}